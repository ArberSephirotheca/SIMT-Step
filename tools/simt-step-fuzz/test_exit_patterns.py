#!/usr/bin/env python3
"""Exercise generated exit probes through the interpreter and source raisers."""

import json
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
PATTERNS = ("break", "continue", "return", "helper-return", "loop-header")


def run(*args, ok=True):
    result = subprocess.run([str(a) for a in args], text=True, capture_output=True,
                            timeout=30, cwd=ROOT)
    if ok and result.returncode:
        raise AssertionError(f"{args}\n{result.stdout}\n{result.stderr}")
    return result


def memory(text):
    return {int(i): int(v) for i, v in re.findall(r"buf0\[(\d+)\] = (-?\d+)", text)}


class ExitPatterns(unittest.TestCase):
    def test_counts_and_reconvergence(self):
        for pattern in PATTERNS:
            for threads, width in ((2, 2), (32, 32), (64, 32), (64, 64), (7, 4)):
                for seed in (0, 1, 7):
                    with self.subTest(pattern=pattern, threads=threads, seed=seed):
                        options = (f"--exit-pattern={pattern}", f"--seed={seed}",
                                   f"--lanes={threads}", f"--subgroup-width={width}")
                        ir = run(FUZZ, *options, "--print-ir").stdout
                        groups = int(re.search(r"fuzz.exit_groups = (\d+)", ir)[1])
                        offset = int(re.search(r"fuzz.exit_offset = (\d+)", ir)[1])
                        result = run(FUZZ, *options, "--run", "--collective-cf",
                                     "--oracle-check-buffers", "--trials=3",
                                     "--schedule-seed=1")
                        self.assertEqual(result.stdout.count("returned=1"), threads)
                        expected = {}
                        for tid in range(threads):
                            start = tid // width * width
                            members = range(start, min(start + width, threads))
                            target = (tid % width + offset) % groups
                            targets = [(t % width + offset) % groups for t in members]
                            expected[tid] = sum(t >= target if pattern == "loop-header"
                                                else t == target for t in targets)
                            expected[threads + tid] = -1 if pattern == "return" else len(targets)
                        self.assertEqual(memory(result.stdout), expected)

    def test_round_trip_and_all_raisers(self):
        with tempfile.TemporaryDirectory() as directory:
            directory = Path(directory)
            for pattern in PATTERNS:
                with self.subTest(pattern=pattern):
                    yaml = directory / f"{pattern}.yaml"
                    source = directory / f"{pattern}.mlir"
                    ir = run(FUZZ, f"--exit-pattern={pattern}", "--seed=0",
                             "--lanes=32", "--subgroup-width=32", "--print-ir",
                             f"--predicate-yaml={yaml}").stdout
                    source.write_text(ir)
                    self.assertIn("buffer: arg0\n    size: 64", yaml.read_text())
                    result = run(RUNNER, source, "--lanes=32", "--subgroup-width=32",
                                 "--collective-cf", f"--init-file={yaml}")
                    self.assertEqual(result.stdout.count("returned=1"), 32)
                    for backend in ("cuda", "hip", "msl", "hlsl", "glsl"):
                        output = directory / f"{pattern}.{backend}"
                        mode = backend + "-amber" if backend in ("hlsl", "glsl") else backend
                        run(RAISER, f"--mlir-to-{mode}", "--no-wrapper",
                            "--subgroup-width=32", f"--buffer-init-yaml={yaml}",
                            source, "-o", output)
                        self.assertTrue(output.stat().st_size)

    def test_legacy_emitters(self):
        for pattern in PATTERNS:
            for backend in ("cuda", "msl", "hlsl"):
                with self.subTest(pattern=pattern, backend=backend):
                    result = run(FUZZ, f"--exit-pattern={pattern}", "--seed=0",
                                 "--lanes=32", "--subgroup-width=32", f"--raise-{backend}")
                    self.assertNotIn("unsupported", result.stdout)
                    if pattern == "continue":
                        self.assertIn("continue;", result.stdout)

    def test_corpus_and_reproducibility(self):
        with tempfile.TemporaryDirectory() as directory:
            run(sys.executable, ROOT / "tools/simt-step-fuzz/generate_tests.py",
                "--fuzzer", FUZZ, "--exit-pattern=random", "--count=5",
                "--max-attempts=5", "--out-dir", directory)
            records = [json.loads(s) for s in (Path(directory) / "manifest.jsonl").read_text().splitlines()]
            self.assertEqual(len(records), 5)
            for record, pattern in zip(records, PATTERNS):
                self.assertTrue(record["oracle_check_buffers"])
                self.assertTrue(record["collective_cf"])
                source = Path(directory) / record["file"]
                self.assertIn(f'fuzz.exit_pattern = "{pattern}"', source.read_text())
                replay = run(FUZZ, "--exit-pattern=random", f'--seed={record["seed"]}',
                             "--lanes=32", "--subgroup-width=32", "--predicate-buffer", "--print-ir")
                self.assertEqual(source.read_text(), replay.stdout)
                self.assertTrue((Path(directory) / record["predicate_yaml"]).exists())

    def test_uniform_mode_rejected(self):
        for pattern in (*PATTERNS, "random"):
            result = run(FUZZ, f"--exit-pattern={pattern}", "--uniform-subgroup-only", ok=False)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("conflicts", result.stderr)

    def test_return_must_match_function_results(self):
        cases = {
            "missing-value.mlir": ('''module {
  func.func @main() -> i32 {
    "simt_step.return"() : () -> ()
  }
}
''', "operand count must match the enclosing function's result count"),
            "wrong-type.mlir": ('''module {
  func.func @main() -> i32 {
    %t = arith.constant true
    "simt_step.return"(%t) : (i1) -> ()
  }
}
''', "operand types must match the enclosing function's result types"),
        }
        with tempfile.TemporaryDirectory() as directory:
            for name, (text, message) in cases.items():
                source = Path(directory) / name
                source.write_text(text)
                result = run(RUNNER, source, ok=False)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(message, result.stderr)

    def test_default_unchanged(self):
        for seed in (0, 1, 7):
            args = (f"--seed={seed}", "--print-ir")
            self.assertEqual(run(FUZZ, *args).stdout,
                             run(FUZZ, *args, "--exit-pattern=none").stdout)


if __name__ == "__main__":
    unittest.main()
