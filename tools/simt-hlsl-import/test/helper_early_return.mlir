// A return nested in a void helper lowers to simt_step.return, which resumes
// the caller after the call.
// MLIR-LABEL: module {
// MLIR:     func.func @main(%arg0: i32, %[[BUF:.*]]: !simt_step.resource<Global, i32>)
// MLIR:       call @helper(%{{.*}}, %[[BUF]]) : (i32, !simt_step.resource<Global, i32>) -> ()
// MLIR:   func.func @helper(%{{.*}}: i32, %{{.*}}: !simt_step.resource<Global, i32>) {
// MLIR:       "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:    "simt_step.return"() : () -> ()
// MLIR:       "simt_step.buffer.store"(
// MLIR-NEXT:  return
