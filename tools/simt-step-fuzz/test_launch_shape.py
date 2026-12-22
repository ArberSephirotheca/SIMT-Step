#!/usr/bin/env python3
"""Check that the tools use the thread count and subgroup width of a test."""

import os
from pathlib import Path
import re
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

# How each harness makes sure that the device uses width W.
WIDTH_REQUEST = {
    "glsl-amber": "REQUIRED_SIZE {W}\n",
    "hlsl-amber": "REQUIRED_SIZE {W}\n",
    "hlsl-directx": "[WaveSize({W})]\n[numthreads(",
    "msl": "if ([pipeline threadExecutionWidth] != {W}) {{\n",
    "cuda": "if (deviceWarpSize != {W}){{\n",
    "hip": "if (deviceWarpSize != {W}){{\n",
}
FULL_SUBGROUPS = ("SubgroupSizeControl.computeFullSubgroups\n",
                  "FULLY_POPULATED on\n")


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

    def test_raiser_uses_width_of_test(self):
        for target, request in WIDTH_REQUEST.items():
            for width in (16, 32, 64):
                with self.subTest(target=target, width=width):
                    result = self.raise_program(
                        target, f"simt.num_threads = [{width}, 1, 1], "
                                f"simt.subgroup_width = {width} : i64", size=width)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertIn(request.format(W=width), result.stdout)
                    if target.endswith("-amber"):
                        self.assertIn("BUFFER expected0 DATA_TYPE int32 DATA\n  "
                                      + f"{width} " * width + "\n", result.stdout)
                        for text in FULL_SUBGROUPS:
                            self.assertIn(text, result.stdout)

    def test_expected_values_follow_width(self):
        # 8 threads in warps of 4, and 8 threads in one incomplete warp of 32.
        for width, count in ((4, 4), (32, 8)):
            result = self.raise_program(
                "glsl-amber", "simt.num_threads = [8, 1, 1], "
                              f"simt.subgroup_width = {width} : i64", size=8)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("BUFFER expected0 DATA_TYPE int32 DATA\n  "
                          + f"{count} " * 8 + "\n", result.stdout)
            # Vulkan forbids the request for full subgroups in the second case.
            for text in FULL_SUBGROUPS:
                (self.assertIn if width == 4 else self.assertNotIn)(text, result.stdout)

    def test_no_size_control(self):
        for target in ("glsl-amber", "hlsl-amber", "hlsl-directx"):
            result = self.raise_program(
                target, "simt.num_threads = [32, 1, 1], simt.subgroup_width = 32 : i64",
                "--no-sizecontrol")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIsNone(re.search("SubgroupSizeControl|SUBGROUP|WaveSize",
                                        result.stdout), result.stdout)

    def test_failed_launch_is_an_error(self):
        for runtime in ("cuda", "hip"):
            result = self.raise_program(
                runtime, "simt.num_threads = [32, 1, 1], simt.subgroup_width = 32 : i64")
            self.assertEqual(result.returncode, 0, result.stderr)
            launch, check, copy = (result.stdout.index(text) for text in (
                "kernel_main<<<", f"if (launchError != {runtime}Success)",
                f"{runtime}MemcpyDeviceToHost"))
            self.assertTrue(launch < check < copy, result.stdout)

    def test_raiser_rejects_bad_width(self):
        cases = {
            "": "@main has no integer simt.subgroup_width attribute",
            ", simt.subgroup_width = 0 : i64": "must be in 1..64, got 0",
            ", simt.subgroup_width = 128 : i64": "must be in 1..64, got 128",
        }
        for attribute, message in cases.items():
            for options in ((), ("--no-interpreter",)):
                with self.subTest(attribute=attribute, options=options):
                    result = self.raise_program(
                        "glsl-amber", "simt.num_threads = [32, 1, 1]" + attribute, *options)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(message, result.stderr)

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
