// Both branches of the if in case 0 return, so no lane reaches the end of the
// case, but the case block still needs a yield.
// MLIR-LABEL: module {
// MLIR:     "simt_step.switch"(
// MLIR:       "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }, {
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }) : (i1) -> ()
// MLIR-NEXT:  "simt_step.yield"(%{{.*}}) {fallthrough = false}
