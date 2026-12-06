// Loop analysis tracks the selector tid & 1 only symbolically. The switch it
// built for analysis used to get a null selector, and the importer crashed.
// MLIR-LABEL: module {
// MLIR:     %[[TID:.*]] = "simt_step.dispatch_thread_id"() : () -> i32
// MLIR:     "simt_step.loop"(
// MLIR:       %[[C1:.*]] = arith.constant 1 : i32
// MLIR-NEXT:  %[[SEL:.*]] = arith.andi %[[TID]], %[[C1]] : i32
// MLIR-NEXT:  %{{.*}} = "simt_step.switch"(%[[SEL]], %{{.*}}) ({
// MLIR:       }) {case_values = array<i64: 0>, default_index = 1 : i64} : (i32, i32) -> i32
