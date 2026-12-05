#!/usr/bin/env python3
"""Run simt-step-runner on each test program and compare its final memory.

Each test/*.mlir file states its expectations in comments:

    // ARGS: --lanes=4 --subgroup-width=4
    // POLICIES: independent collective-cf sync-cf
    // MEMORY: buf0[0] = 4

The runner must succeed under every listed control-flow policy, and the set
of written buffer entries must equal the MEMORY lines exactly.
"""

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
ENTRY = re.compile(r"buf\d+\[\d+\] = -?\d+")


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
            self.assertTrue(policies, f"{program.name}: no POLICIES line")
            for policy in policies:
                with self.subTest(program=program.name, policy=policy):
                    result = subprocess.run(
                        [str(RUNNER), *args, *POLICY_FLAGS[policy], str(program)],
                        text=True, capture_output=True, timeout=60)
                    self.assertEqual(result.returncode, 0,
                                     (result.stdout + result.stderr)[-2000:])
                    # Memory goes to stdout; stderr may carry debug output.
                    got = sorted(ENTRY.findall(result.stdout))
                    self.assertEqual(got, want)


if __name__ == "__main__":
    sys.exit(unittest.main())
