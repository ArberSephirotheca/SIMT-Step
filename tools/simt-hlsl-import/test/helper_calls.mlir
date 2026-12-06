// Each helper becomes a func.func whose parameters are its own, then every
// global resource; a call passes the caller's resource values. add returns a
// value from the top level of its body; mark has a loop.
// MLIR-LABEL: module {
// MLIR:     func.func @main(%arg0: i32, %[[BUF:.*]]: !simt_step.resource<Global, i32>)
// MLIR:       %[[SUM:.*]] = func.call @add(%{{.*}}, %{{.*}}, %{{.*}}) : (i32, i32, !simt_step.resource<Global, i32>) -> i32
// MLIR:         func.call @mark(%{{.*}}, %[[SUM]], %{{.*}}) : (i32, i32, !simt_step.resource<Global, i32>) -> ()
// MLIR:   func.func @add(%[[A:.*]]: i32, %[[B:.*]]: i32, %{{.*}}: !simt_step.resource<Global, i32>) -> i32 {
// MLIR-NEXT:  %[[R:.*]] = arith.addi %[[A]], %[[B]] : i32
// MLIR-NEXT:  return %[[R]] : i32
// MLIR:   func.func @mark(%{{.*}}: i32, %{{.*}}: i32, %{{.*}}: !simt_step.resource<Global, i32>) {
// MLIR:       "simt_step.loop"(
// MLIR:         "simt_step.buffer.store"(
