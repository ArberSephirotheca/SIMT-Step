// MLIR-LABEL: module {
// MLIR:   func.func @main(%{{.*}}: vector<3xi32>) attributes {simt.num_threads = array<i64: 1, 1, 1>} {
// MLIR:     %[[TID:.*]] = "simt_step.dispatch_thread_id"() : () -> vector<3xi32>
// MLIR:     %[[X:.*]] = vector.extract %[[TID]][0] : i32 from vector<3xi32>
// MLIR:     %[[ZERO:.*]] = arith.constant 0 : i32
// MLIR:     %[[PRED:.*]] = arith.cmpi eq, %[[X]], %[[ZERO]] : i32
// MLIR:     %[[COUNT:.*]] = "simt_step.wave_count_bits"(%[[PRED]]) : (i1) -> i32
// MLIR:     %[[ZERO2:.*]] = arith.constant 0 : i32
// MLIR:     %[[NONE:.*]] = arith.cmpi eq, %[[COUNT]], %[[ZERO2]] : i32
// MLIR:     "simt_step.if"(%[[NONE]]) ({
// MLIR-NEXT:  "simt_step.return"() : () -> ()
// MLIR-NEXT: }, {
// MLIR-NEXT: }) : (i1) -> ()
// MLIR-NEXT: return
