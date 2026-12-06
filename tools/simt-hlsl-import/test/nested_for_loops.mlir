// The outer loop carries acc and i. The inner counter j is declared in the
// outer body, so the outer loop must not carry it: it has no value before the
// loop, and the import failed with "reference to unknown loop variable".
// MLIR-LABEL: module {
// MLIR:     %{{.*}}:2 = "simt_step.loop"(
// MLIR:       %{{.*}}:3 = "simt_step.loop"(
// MLIR:           "simt_step.break"(
// MLIR:           "simt_step.continue"(
// MLIR:       }) : (i32, i32, i32) -> (i32, i32, i32)
// MLIR:     }) : (i32, i32) -> (i32, i32)
