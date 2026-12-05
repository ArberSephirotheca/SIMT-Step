// A return inside a loop body exits through simt_step.return; the lanes that
// stay keep the carried values, the rest of the body, and the code after the
// loop.
// MLIR-LABEL: module {
// MLIR:   func.func @main(
// MLIR:     %[[TID:.*]] = "simt_step.dispatch_thread_id"() : () -> i32
// MLIR:     %[[LOOP:.*]]:2 = "simt_step.loop"(
// MLIR:     ^bb0(%[[RES:.*]]: !simt_step.resource<Global, i32>, %[[I:.*]]: i32):
// MLIR:       %[[HIT:.*]] = arith.cmpi eq, %[[I]], %[[TID]] : i32
// MLIR:       %[[IF:.*]]:2 = "simt_step.if"(%[[HIT]]) ({
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR-NEXT:  }, {
// MLIR-NEXT:    "simt_step.yield"(%[[RES]], %[[I]]) : (!simt_step.resource<Global, i32>, i32) -> ()
// MLIR-NEXT:  }) : (i1) -> (!simt_step.resource<Global, i32>, i32)
// MLIR-NEXT:  "simt_step.buffer.store"(%[[IF]]#0, %[[TID]], %[[IF]]#1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
// MLIR:     %[[NINE:.*]] = arith.constant 9 : i32
// MLIR-NEXT: "simt_step.buffer.store"(%[[LOOP]]#0, %[[TID]], %[[NINE]]) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
// MLIR-NEXT: return
