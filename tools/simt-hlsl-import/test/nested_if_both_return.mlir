// Both branches of the inner if return, so no lane reaches the end of the
// outer then region, but that region still needs a terminator.
// MLIR-LABEL: module {
// MLIR:     "simt_step.if"(%{{.*}}) ({
// MLIR:       "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }, {
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }) : (i1) -> ()
// MLIR-NEXT:  "simt_step.yield"() : () -> ()
// MLIR-NEXT: }, {
