// An if that changes no variable has no results; its then region still needs
// a yield.
// MLIR-LABEL: module {
// MLIR:     "simt_step.if"(%{{.*}}) ({
// MLIR:       %{{.*}} = arith.addi
// MLIR-NEXT:  "simt_step.yield"() : () -> ()
// MLIR-NEXT: }, {
