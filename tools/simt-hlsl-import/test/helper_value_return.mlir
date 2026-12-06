// A return with a value nested in a loop, an if, or a switch case lowers to
// simt_step.return with the value; it used to fail with "return with a value
// inside control flow is not supported". In a switch case the return goes in
// an if whose condition is true.
// MLIR-LABEL: module {
// MLIR:   func.func @firstAtLeast(
// MLIR:       %{{.*}} = "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:    "simt_step.return"(%[[I:.*]]) : (i32) -> ()
// MLIR-NEXT:  }, {
// MLIR-NEXT:    "simt_step.yield"(%[[I]]) : (i32) -> ()
// MLIR:     return %{{.*}} : i32
// MLIR:   func.func @classify(
// MLIR:     "simt_step.switch"(
// MLIR:       %[[C10:.*]] = arith.constant 10 : i32
// MLIR-NEXT:  %[[TRUE:.*]] = arith.constant true
// MLIR-NEXT:  "simt_step.if"(%[[TRUE]]) ({
// MLIR-NEXT:    "simt_step.return"(%[[C10]]) : (i32) -> ()
// MLIR:         "simt_step.return"(%{{.*}}) : (i32) -> ()
