// The body's if breaks in one branch and returns in the other, so no lane
// reaches the end of the body, but the body still needs a yield.
// MLIR-LABEL: module {
// MLIR:     "simt_step.loop"(
// MLIR:       %[[IF:.*]] = "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:    "simt_step.break"(%{{.*}}) : (i32) -> ()
// MLIR-NEXT:  }, {
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }) : (i1) -> i32
// MLIR-NEXT:  "simt_step.yield"(%[[IF]]) : (i32) -> ()
