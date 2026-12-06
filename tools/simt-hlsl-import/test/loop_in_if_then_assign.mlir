// The assignment after the loop reads acc. Analysis of the outer if used to
// take acc from the loop body's analysis region after that region was freed,
// and the importer crashed.
// MLIR-LABEL: module {
// MLIR:     %{{.*}} = "simt_step.if"(
// MLIR:       %[[LOOP:.*]]:2 = "simt_step.loop"(
// MLIR:           "simt_step.return"() : () -> ()
// MLIR:       }) : (i32, i32) -> (i32, i32)
// MLIR-NEXT:  %[[C100:.*]] = arith.constant 100 : i32
// MLIR-NEXT:  %[[SUM:.*]] = arith.addi %[[LOOP]]#0, %[[C100]] : i32
// MLIR-NEXT:  "simt_step.yield"(%[[SUM]]) : (i32) -> ()
