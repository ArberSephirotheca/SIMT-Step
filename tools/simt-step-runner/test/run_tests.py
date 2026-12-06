#!/usr/bin/env python3
"""Run simt-step-runner on each test program and compare its final memory.

Each test/*.mlir file states its expectations in comments:

    // ARGS: --lanes=4 --subgroup-width=4
    // POLICIES: independent collective-cf sync-cf
    // SEEDS: 20
    // MEMORY: buf0[0] = 4

The runner must succeed under every listed control-flow policy, and the set
of written buffer entries must equal the MEMORY lines exactly. Each policy
runs once in FIFO order and, with SEEDS: N, also under --random-schedule with
seeds 1 to N.
"""

import itertools
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import unittest

HERE = Path(__file__).resolve().parent
RUNNER = Path(os.environ.get(
    "SIMT_STEP_RUNNER",
    HERE.parents[2] / "build/tools/simt-step-runner/simt-step-runner"))
POLICY_FLAGS = {"independent": [], "collective-cf": ["--collective-cf"],
                "sync-cf": ["--sync-cf"]}
# The runner prints a buffer that is not a block argument as "res".
ENTRY = re.compile(r"(?:buf\d+|res)\[\d+\] = -?\d+")


def directives(text, name):
    prefix = f"// {name}:"
    return [line[len(prefix):].strip() for line in text.splitlines()
            if line.startswith(prefix)]


class RunnerPrograms(unittest.TestCase):
    def test_programs(self):
        programs = sorted(HERE.glob("*.mlir"))
        self.assertTrue(programs, "no test programs found")
        for program in programs:
            text = program.read_text()
            args = shlex.split(" ".join(directives(text, "ARGS")))
            policies = " ".join(directives(text, "POLICIES")).split()
            want = sorted(directives(text, "MEMORY"))
            seed_lines = directives(text, "SEEDS")
            self.assertLessEqual(len(seed_lines), 1,
                                 f"{program.name}: more than one SEEDS line")
            self.assertTrue(not seed_lines or seed_lines[0].isdigit(),
                            f"{program.name}: SEEDS must be a number")
            seeds = int(seed_lines[0]) if seed_lines else 0
            self.assertTrue(policies, f"{program.name}: no POLICIES line")
            schedules = [[]] + [["--random-schedule", f"--schedule-seed={s}"]
                                for s in range(1, seeds + 1)]
            for policy, schedule in itertools.product(policies, schedules):
                with self.subTest(program=program.name, policy=policy,
                                  schedule=" ".join(schedule) or "fifo"):
                    result = subprocess.run(
                        [str(RUNNER), *args, *POLICY_FLAGS[policy], *schedule,
                         str(program)],
                        text=True, capture_output=True, timeout=60)
                    self.assertEqual(result.returncode, 0,
                                     (result.stdout + result.stderr)[-2000:])
                    # Memory goes to stdout; stderr may carry debug output.
                    got = sorted(ENTRY.findall(result.stdout))
                    self.assertEqual(got, want)


if __name__ == "__main__":
    sys.exit(unittest.main())
