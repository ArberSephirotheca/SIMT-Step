// A case block must end with simt_step.yield, so the return in case 0 goes in
// an if whose condition is true, and the case's yield after it is never
// reached. The import used to fail with "return directly inside a switch case
// is not supported".
// MLIR-LABEL: module {
// MLIR:     %{{.*}} = "simt_step.switch"(
// MLIR-NEXT: ^bb0(%[[ARG:.*]]: !simt_step.resource<Global, i32>):
// MLIR-NEXT:   %[[TRUE:.*]] = arith.constant true
// MLIR-NEXT:   "simt_step.if"(%[[TRUE]]) ({
// MLIR-NEXT:     "simt_step.return"() : () -> ()
// MLIR-NEXT:   }, {
// MLIR-NEXT:   }) : (i1) -> ()
// MLIR-NEXT:   "simt_step.yield"(%[[ARG]]) {fallthrough = false}
