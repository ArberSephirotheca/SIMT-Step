#!/usr/bin/env python3
"""Check that the tools reject a launch that does not fit a lane mask."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
BUILD = Path(os.environ.get("SIMT_FUZZ_BUILD_DIR", ROOT / "build"))
FUZZ = BUILD / "tools/simt-step-fuzz/simt-step-fuzz"
RUNNER = BUILD / "tools/simt-step-runner/simt-step-runner"
RAISER = BUILD / "tools/simt-step-test-raiser/simt-step-test-raiser"
GENERATE = ROOT / "tools/simt-step-fuzz/generate_tests.py"

# Each thread stores the number of threads in its subgroup.
PROGRAM = """module {
  func.func @main(%%buf: !simt_step.resource<Global, i32>) attributes {%s} {
    %%tid = "simt_step.dispatch_thread_id"() : () -> i32
    %%true = arith.constant true
    %%count = "simt_step.wave_count_bits"(%%true) : (i1) -> i32
    "simt_step.buffer.store"(%%buf, %%tid, %%count) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
"""


def run(*args):
    return subprocess.run([str(a) for a in args], text=True, capture_output=True,
                          timeout=30, cwd=ROOT)


class LaunchShape(unittest.TestCase):
    def raise_program(self, target, attributes, *options, size=64):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "test.mlir"
            source.write_text(PROGRAM % attributes)
            yaml = Path(directory) / "test.yaml"
            yaml.write_text(f"buffers:\n  - buffer: arg0\n    size: {size}\n"
                            "    fill: 0\n    entries: []\n")
            return run(RAISER, source, f"--mlir-to-{target}",
                       f"--buffer-init-yaml={yaml}", *options)

    def test_raiser_rejects_too_many_threads(self):
        result = self.raise_program(
            "glsl-amber", "simt.num_threads = [65, 1, 1], simt.subgroup_width = 32 : i64")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("must be in 1..64, got 65 and 32", result.stderr)

    def test_tools_reject_shape_outside_lane_mask(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "test.mlir"
            source.write_text(PROGRAM % "simt.num_threads = [32, 1, 1]")
            corpus = Path(directory) / "corpus"
            commands = ((RUNNER, source), (FUZZ, "--seed=1", "--print-ir"),
                        (sys.executable, GENERATE, "--fuzzer", FUZZ, "--count=1",
                         "--out-dir", corpus))
            for command in commands:
                for lanes, width in ((0, 32), (65, 32), (32, 0), (32, 65), (128, 128)):
                    with self.subTest(tool=command[0], lanes=lanes, width=width):
                        result = run(*command, f"--lanes={lanes}", f"--subgroup-width={width}")
                        self.assertNotEqual(result.returncode, 0)
                        self.assertIn("must be in 1..64", result.stderr)
                        self.assertNotIn("func.func", result.stdout)
                self.assertFalse(corpus.exists())
                accepted = run(*command, "--lanes=64", "--subgroup-width=64")
                self.assertEqual(accepted.returncode, 0, accepted.stderr)


if __name__ == "__main__":
    unittest.main()
