// Both branches return, but the function body still needs its own
// terminator after the if.
// MLIR-LABEL: module {
// MLIR:     "simt_step.if"(%{{.*}}) ({
// MLIR-NEXT:  "simt_step.return"() : () -> ()
// MLIR-NEXT: }, {
// MLIR-NEXT:  "simt_step.return"() : () -> ()
// MLIR-NEXT: }) : (i1) -> ()
// MLIR-NEXT: return
