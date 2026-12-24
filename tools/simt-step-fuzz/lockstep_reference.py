"""Second implementation of full maximal reconvergence, for generated fuzz tests.

It executes the threads of one warp in lockstep over the structured MLIR: every
construct runs with the set of threads that entered it, and the threads that
finish it are together again behind it. It shares no code with the CPS
interpreter that computes the expected values of the suites, so a disagreement
between the two is a bug in one of them.
"""

import re


CASE = re.compile(r"^\^bb\d+(?:\((.*)\))?:")
RESULT = re.compile(r"^(%[\w$.]+)(?::(\d+))? = (.*)$")
NAME = re.compile(r"%[\w$.]+(?:#\d+)?")


class Op:
    def __init__(self, results, name, args, text):
        self.results, self.name, self.args, self.text = results, name, args, text
        self.regions = []


class Block:
    def __init__(self, args=()):
        self.args, self.ops = list(args), []


def parse(text):
    """Returns {function name: (argument names, Block)}."""
    functions = {}
    stack = []  # open regions: lists of blocks
    owners = []  # operations whose regions are open
    for line in text.splitlines():
        line = line.split("  // ")[0].strip()
        if not line or line in ("module {", "module attributes {"):
            continue
        if line.startswith("func.func"):
            name = re.search(r"@(\w+)", line)[1]
            header = line.split(")", 1)[0] if "attributes" not in line else line.split(") attributes")[0]
            block = Block()
            functions[name] = (NAME.findall(header), block)
            stack = [[block]]
            continue
        label = CASE.match(line)
        if label:
            args = NAME.findall(label[1] or "")
            blocks = stack[-1]
            if len(blocks) == 1 and not blocks[0].ops and not blocks[0].args:
                blocks[0].args = args
            else:
                blocks.append(Block(args))
            continue
        if line.startswith("}, {"):
            owners[-1].regions.append(stack.pop())
            stack.append([Block()])
            continue
        if line.startswith("})"):
            op = owners.pop()
            op.regions.append(stack.pop())
            op.text += line
            continue
        if line == "}":
            continue
        match = RESULT.match(line)
        results, body = [], line
        if match:
            count = int(match[2] or 0)
            results = [f"{match[1]}#{i}" for i in range(count)] if count else [match[1]]
            body = match[3]
        opens = body.endswith("({")
        name = re.match(r'"?([\w.]+)"?', body)[1]
        rest = body[body.index(name) + len(name):]
        op = Op(results, name, NAME.findall(rest.split(" : ")[0]), body)
        stack[-1][-1].ops.append(op)
        if opens:
            owners.append(op)
            stack.append([Block()])
    return functions


class Warp:
    def __init__(self, text, buffers, width):
        self.functions = parse(text)
        self.width = width
        self.buffers = buffers  # argument index -> {index: value}
        self.written = {}  # index in argument 0 -> value
        self.writer = {}  # index in argument 0 -> thread

    def run(self):
        args, block = self.functions["main"]
        env = {name: [("buffer", i)] * self.width for i, name in enumerate(args)}
        self.block(block, frozenset(range(self.width)), env)
        return self.written

    def block(self, block, threads, env):
        """Runs `block`. Returns {thread: (how it left, values)}."""
        left = {}
        for op in block.ops:
            if not threads:
                break
            done = self.op(op, threads, env)
            if done:
                left.update(done)
                threads = threads - done.keys()
        return left

    def op(self, op, threads, env):
        kind = op.name.split(".", 1)[-1]
        values = [env[a] for a in op.args if a in env]

        def assign(function):
            old = env.setdefault(op.results[0], [None] * self.width)
            for t in threads:
                old[t] = function(t)

        if op.name == "arith.constant":
            token = op.text.split()[1]
            constant = {"true": 1, "false": 0}.get(token)
            assign(lambda t: int(token) if constant is None else constant)
        elif kind in ("addi", "muli", "remsi", "cmpi", "select", "index_cast", "andi"):
            predicate = re.search(r"cmpi (\w+),", op.text)
            assign(lambda t: self.arith(kind, predicate and predicate[1], [v[t] for v in values]))
        elif kind in ("dispatch_thread_id", "lane_id"):
            assign(lambda t: t)
        elif kind == "subgroup_id":
            assign(lambda t: 0)
        elif kind == "wave_count_bits":
            count = sum(values[0][t] for t in threads)
            assign(lambda t: count)
        elif kind == "buffer.load":
            assign(lambda t: self.buffers[values[0][t][1]].get(values[1][t], 0))
        elif kind == "buffer.store":
            for t in threads:
                index = values[1][t]
                if values[0][t] != ("buffer", 0) or self.writer.setdefault(index, t) != t:
                    raise ValueError(f"thread {t} writes a slot that is not its own: {index}")
                self.written[index] = values[2][t]
        elif op.name in ("call", "func.call"):
            names, body = self.functions[re.search(r"@(\w+)", op.text)[1]]
            self.block(body, threads, dict(zip(names, values)))
        elif kind in ("yield", "break", "continue", "return", "condition"):
            return {t: (kind, [v[t] for v in values]) for t in threads}
        elif kind == "if":
            return self.if_(op, threads, values[0], env)
        elif kind == "loop":
            return self.loop(op, threads, values, env)
        elif kind == "switch":
            return self.switch(op, threads, values, env)
        else:
            raise ValueError(f"unknown operation: {op.text}")
        return {}

    @staticmethod
    def arith(kind, predicate, v):
        if kind == "addi":
            return v[0] + v[1]
        if kind == "muli":
            return v[0] * v[1]
        if kind == "andi":
            return v[0] & v[1]
        if kind == "remsi":
            assert v[0] >= 0 and v[1] > 0
            return v[0] % v[1]
        if kind == "select":
            return v[1] if v[0] else v[2]
        if kind == "index_cast":
            return v[0]
        return int({"eq": v[0] == v[1], "ne": v[0] != v[1], "slt": v[0] < v[1]}[predicate])

    def finish(self, op, env, left):
        """Stores the results of the threads that yielded; returns the others."""
        for t, (how, values) in left.items():
            if how == "yield":
                for name, value in zip(op.results, values):
                    env.setdefault(name, [None] * self.width)[t] = value
        return {t: exit for t, exit in left.items() if exit[0] != "yield"}

    def enter(self, block, carried, env):
        for i, name in enumerate(block.args):
            slot = env.setdefault(name, [None] * self.width)
            for t, values in carried.items():
                slot[t] = values[i]
        return self.block(block, frozenset(carried), env)

    def if_(self, op, threads, condition, env):
        then = frozenset(t for t in threads if condition[t])
        left = self.block(op.regions[0][0], then, env)
        left.update(self.block(op.regions[1][0], threads - then, env))
        return self.finish(op, env, left)

    def loop(self, op, threads, inits, env):
        carried = {t: [v[t] for v in inits] for t in threads}
        left = {}
        while carried:
            tested = self.enter(op.regions[0][0], carried, env)
            left.update({t: ("yield", v[1:]) for t, (_, v) in tested.items() if not v[0]})
            body = self.enter(op.regions[1][0], {t: v[1:] for t, (_, v) in tested.items() if v[0]}, env)
            carried = {t: v for t, (how, v) in body.items() if how in ("yield", "continue")}
            left.update({t: ("yield", v) for t, (how, v) in body.items() if how == "break"})
            left.update({t: (how, v) for t, (how, v) in body.items() if how == "return"})
        return self.finish(op, env, left)

    def switch(self, op, threads, values, env):
        labels = [int(v) for v in re.search(r"case_values = array<i64(?:: ([^>]*))?>", op.text)[1].split(",")]
        default = int(re.search(r"default_index = (\d+)", op.text)[1])
        blocks = op.regions[0]
        order = list(labels)
        order.insert(default, None)
        assert len(order) == len(blocks)
        carried, left = {}, {}
        for block, label in zip(blocks, order):
            for t in threads:
                selector = values[0][t]
                if selector == label or (label is None and selector not in labels):
                    carried[t] = [v[t] for v in values[1:]]
            done = self.enter(block, carried, env)
            falls = "fallthrough = true" in block.ops[-1].text
            carried = {t: v for t, (how, v) in done.items() if how == "yield" and falls}
            left.update({t: exit for t, exit in done.items() if t not in carried})
        left.update({t: ("yield", v) for t, v in carried.items()})
        return self.finish(op, env, left)


def read_buffers(yaml):
    """Reads the initial buffer contents that generate_tests.py writes."""
    buffers = {0: {}}
    current = None
    for line in yaml.splitlines():
        name = re.search(r"buffer: arg(\d+)", line)
        entry = re.search(r"index: (\d+), value: (-?\d+)", line)
        if name:
            current = buffers.setdefault(int(name[1]), {})
        elif entry:
            current[int(entry[1])] = int(entry[2])
    return buffers


def expected_counts(mlir, yaml, width):
    """Returns {index in the output buffer: value} for one complete warp."""
    return Warp(mlir, read_buffers(yaml), width).run()
