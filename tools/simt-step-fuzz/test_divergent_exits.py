#!/usr/bin/env python3
"""Check loops that threads leave in different iterations, in the standard suites."""

import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

from lockstep_reference import expected_counts
from validate_uniform_subgroup import validate_uniform_subgroup_placement


ROOT = Path(__file__).resolve().parents[2]
BUILD = Path(os.environ.get("SIMT_FUZZ_BUILD_DIR", ROOT / "build"))
FUZZ = BUILD / "tools/simt-step-fuzz/simt-step-fuzz"
RAISER = BUILD / "tools/simt-step-test-raiser/simt-step-test-raiser"
SUITES = {
    "fuzz-tests_uniform": ["--no-subgroup-in-switch", "--uniform-subgroup-only"],
    "fuzz-tests-switch-no-subgroup": ["--no-subgroup-in-switch"],
    "fuzz-tests-switch-subgroup": [],
}
PROFILE = [
    "--break-continue-rate=0.3", "--complex-helper", "--helper-subgroup-ids",
    "--post-switch-wave-op-rate=0.3", "--non-uniform-helper-call-rate=0.3",
    "--helper-call-post-switch-rate=0.3", "--helper-call-max-depth=2",
    "--helper-call-nest-loop-rate=0.3",
]
# An `if` whose body leaves the loop. The generator writes nothing between the
# participant count and the exit.
EXIT = re.compile(r'"simt_step\.if"\(%\w+\) \(\{\n(?P<body>(?:(?!\s*\}).*\n)*?)'
                  r'\s*"simt_step\.(?P<kind>break|continue|return)"')


def run(*args, ok=True):
    result = subprocess.run([str(a) for a in args], text=True, capture_output=True,
                            timeout=60, cwd=ROOT)
    if ok and result.returncode:
        raise AssertionError(f"{args}\n{result.stdout}\n{result.stderr}")
    return result


class DivergentExits(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.directory = Path(directory.name)

    def generate(self, suite, seed, width, rate):
        """Returns the module, its initial buffers, and the oracle's output buffer."""
        yaml = self.directory / "test.yaml"
        options = [f"--seed={seed}", f"--lanes={width}", f"--subgroup-width={width}",
                   f"--divergent-exit-rate={rate}", *PROFILE, *SUITES[suite]]
        module = run(FUZZ, *options, "--print-ir", f"--predicate-yaml={yaml}").stdout
        oracle = run(FUZZ, *options, "--predicate-buffer", "--run", "--collective-cf",
                     "--trials=2", "--schedule-seed=1", "--oracle-check-buffers").stdout
        counts = {int(i): int(v) for i, v in re.findall(r"buf0\[(\d+)\] = (-?\d+)", oracle)}
        return module, yaml.read_text(), counts

    def test_oracle_agrees_with_lockstep_reference(self):
        kinds = {suite: set() for suite in SUITES}
        for suite in SUITES:
            for width, seeds in ((32, 40), (16, 10), (64, 10), (2, 5)):
                for seed in range(1, seeds + 1):
                    with self.subTest(suite=suite, width=width, seed=seed):
                        module, yaml, counts = self.generate(suite, seed, width, 1)
                        self.assertEqual(counts, expected_counts(module, yaml, width))
                        kinds[suite].update(m["kind"] for m in EXIT.finditer(module))
                        if suite == "fuzz-tests_uniform":
                            self.assertEqual(set(counts.values()), {width})
        for suite, found in kinds.items():
            self.assertEqual(found, {"break", "continue", "return"}, suite)

    def test_exit_path_counts_the_leaving_threads(self):
        partial = 0
        for seed in range(1, 21):
            module, _, _ = self.generate("fuzz-tests-switch-no-subgroup", seed, 32, 1)
            partial += sum("wave_count_bits" in m["body"] for m in EXIT.finditer(module))
        self.assertGreater(partial, 0)

    def test_full_warp_suite_never_returns_from_the_kernel(self):
        for seed in range(1, 41):
            module, _, _ = self.generate("fuzz-tests_uniform", seed, 32, 1)
            self.assertNotIn('"simt_step.return"', module.split("func.func @main")[1])

    def test_validator_rejects_a_count_after_a_partial_return(self):
        module = '''module {
  func.func @main(%c: i1) {
    "simt_step.if"(%c) ({
      "simt_step.return"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    COUNT
    return
  }
  func.func @other() {
    OTHER
    return
  }
}
'''
        count = '%n = "simt_step.wave_count_bits"(%c) : (i1) -> i32'
        self.assertEqual(len(validate_uniform_subgroup_placement(module.replace("COUNT", count))), 1)
        self.assertEqual(validate_uniform_subgroup_placement(module.replace("OTHER", count)), [])

    def test_rate_must_be_a_probability(self):
        for rate in ("-0.1", "1.5"):
            result = run(FUZZ, f"--divergent-exit-rate={rate}", ok=False)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("--divergent-exit-rate must be in [0,1]", result.stderr)

    def test_raisers_declare_variables_outside_loops(self):
        """A declaration in a loop body can hide how a compiler groups the exits."""
        module, yaml, _ = self.generate("fuzz-tests-switch-subgroup", 1, 32, 1)
        source, init = self.directory / "test.mlir", self.directory / "test.yaml"
        source.write_text(module)
        for target in ("cuda", "hip", "msl", "hlsl-amber", "glsl-amber"):
            with self.subTest(target=target):
                text = run(RAISER, f"--mlir-to-{target}", "--no-wrapper",
                           f"--buffer-init-yaml={init}", source).stdout
                loops = 0
                lines = text.splitlines()
                for start, line in enumerate(lines):
                    if line.strip() != "while (true) {":
                        continue
                    loops += 1
                    close = line[:len(line) - len(line.lstrip())] + "}"
                    body = lines[start + 1:lines.index(close, start)]
                    declared = [l for l in body if re.match(r"\s*\w+ v\d+\b", l)
                                and not l.split()[0] == "return"]
                    self.assertEqual(declared, [])
                self.assertGreater(loops, 0)

    def test_maximal_reconvergence_mode(self):
        module, _, _ = self.generate("fuzz-tests-switch-no-subgroup", 1, 32, 1)
        source, init = self.directory / "test.mlir", self.directory / "test.yaml"
        source.write_text(module)
        added = {
            "DEVICE_EXTENSION VK_KHR_shader_maximal_reconvergence",
            "DEVICE_FEATURE ShaderMaximalReconvergenceFeaturesKHR.shaderMaximalReconvergence",
            "#extension GL_EXT_maximal_reconvergence   : require",
            "void main() [[maximally_reconverges]] {",
        }
        command = (RAISER, "--no-wrapper", f"--buffer-init-yaml={init}", source)
        plain = run(*command, "--mlir-to-glsl-amber").stdout.splitlines()
        maximal = run(*command, "--mlir-to-glsl-amber", "--maximal-reconvergence").stdout.splitlines()
        self.assertEqual(set(maximal) - set(plain), added)
        self.assertEqual(set(plain) - set(maximal), {"void main(){"})
        for target in ("cuda", "hip", "msl", "hlsl-amber"):
            with self.subTest(target=target):
                result = run(*command, f"--mlir-to-{target}", "--maximal-reconvergence", ok=False)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("--maximal-reconvergence needs --mlir-to-glsl-amber", result.stderr)


if __name__ == "__main__":
    unittest.main()
