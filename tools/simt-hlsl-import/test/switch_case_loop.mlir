// The loop counter i is declared in case 0, so the switch carries only the
// buffer: i has no value before the switch, and the import failed with
// "reference to unknown switch variable".
// MLIR-LABEL: module {
// MLIR:     %{{.*}} = "simt_step.switch"(%{{.*}}, %arg1) ({
// MLIR-NEXT: ^bb0(%{{.*}}: !simt_step.resource<Global, i32>):
// MLIR:       %{{.*}} = "simt_step.loop"(
// MLIR:           "simt_step.return"() : () -> ()
// MLIR:       }) : (i32) -> i32
// MLIR:     }) {case_values = array<i64: 0, 1>, default_index = 2 : i64} : (i32, !simt_step.resource<Global, i32>) -> !simt_step.resource<Global, i32>
