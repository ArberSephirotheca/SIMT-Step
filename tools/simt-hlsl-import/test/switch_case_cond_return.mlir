// A return nested in an if inside a case exits only the lanes that take it;
// the other lanes still fall through into the next case.
// MLIR-LABEL: module {
// MLIR:     "simt_step.switch"(
// MLIR-NEXT: ^bb0(%[[RES:.*]]: !simt_step.resource<Global, i32>):
// MLIR:       "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }, {
// MLIR-NEXT:  }) : (i1) -> ()
// MLIR:       "simt_step.buffer.store"(%[[RES]], %{{.*}}, %{{.*}})
// MLIR-NEXT:  "simt_step.yield"(%[[RES]]) {fallthrough = true}
// MLIR-NEXT: ^bb1(
