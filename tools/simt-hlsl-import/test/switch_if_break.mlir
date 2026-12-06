// A break inside an if in a case leaves the switch only for the lanes that
// take it: case 0 still falls through into case 1, and the if verifies
// without an enclosing loop.
// MLIR-LABEL: module {
// MLIR:   func.func @main(%arg0: i32, %arg1: !simt_step.resource<Global, i32>) attributes {simt.num_threads = array<i64: 4, 1, 1>} {
// MLIR:     %[[DISPATCH:.*]] = "simt_step.dispatch_thread_id"() : () -> i32
// MLIR:     %[[C0:.*]] = arith.constant 0 : i32
// MLIR:     %[[SWITCH:.*]] = "simt_step.switch"(%[[DISPATCH]], %[[C0]]) ({
// MLIR:     ^bb0(%[[CASE0_VAL:.*]]: i32):
// MLIR:       "simt_step.yield"(%[[CASE0_VAL]]) {fallthrough = true} : (i32) -> ()
// MLIR:     ^bb1(%{{.*}}: i32):
// MLIR:       %[[C1:.*]] = arith.constant 1 : i32
// MLIR:       %[[C2:.*]] = arith.constant 2 : i32
// MLIR:       %[[IS2:.*]] = arith.cmpi eq, %[[DISPATCH]], %[[C2]] : i32
// MLIR:       "simt_step.if"(%[[IS2]]) ({
// MLIR:         "simt_step.break"(%[[C1]]) : (i32) -> ()
// MLIR:       }, {
// MLIR:       }) : (i1) -> ()
// MLIR:       %[[C2B:.*]] = arith.constant 2 : i32
// MLIR:       "simt_step.yield"(%[[C2B]]) {fallthrough = true} : (i32) -> ()
// MLIR:     ^bb2(%[[CASE1_VAL:.*]]: i32):
// MLIR:       %[[C10:.*]] = arith.constant 10 : i32
// MLIR:       %[[ADD:.*]] = arith.addi %[[CASE1_VAL]], %[[C10]] : i32
// MLIR:       "simt_step.yield"(%[[ADD]]) {fallthrough = false} : (i32) -> ()
// MLIR:     ^bb3(%{{.*}}: i32):
// MLIR:       %[[C7:.*]] = arith.constant 7 : i32
// MLIR:       "simt_step.yield"(%[[C7]]) {fallthrough = false} : (i32) -> ()
// MLIR:     }) {case_values = array<i64: 0, 2, 1>, default_index = 3 : i64} : (i32, i32) -> i32
// MLIR:     "simt_step.buffer.store"(%arg1, %[[DISPATCH]], %[[SWITCH]]) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
// MLIR:     return
// MLIR:   }
// MLIR: }
