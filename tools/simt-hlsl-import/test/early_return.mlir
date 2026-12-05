// The store after the early return must stay, and the function must still
// end with func.return.
// MLIR-LABEL: module {
// MLIR:   func.func @main(%{{.*}}: i32, %[[BUF:.*]]: !simt_step.resource<Global, i32>) attributes {simt.num_threads = array<i64: 4, 1, 1>} {
// MLIR:     %[[TID:.*]] = "simt_step.dispatch_thread_id"() : () -> i32
// MLIR:     %[[ZERO:.*]] = arith.constant 0 : i32
// MLIR:     %[[COND:.*]] = arith.cmpi eq, %[[TID]], %[[ZERO]] : i32
// MLIR:     "simt_step.if"(%[[COND]]) ({
// MLIR-NEXT:  "simt_step.return"() : () -> ()
// MLIR-NEXT: }, {
// MLIR-NEXT: }) : (i1) -> ()
// MLIR-NEXT: %[[ONE:.*]] = arith.constant 1 : i32
// MLIR-NEXT: "simt_step.buffer.store"(%[[BUF]], %[[TID]], %[[ONE]]) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
// MLIR-NEXT: return
