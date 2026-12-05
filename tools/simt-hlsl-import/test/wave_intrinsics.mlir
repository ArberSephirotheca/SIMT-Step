// MLIR-LABEL: module {
// MLIR:   func.func @main(%{{.*}}: i32) attributes {simt.num_threads = array<i64: 1, 1, 1>} {
// MLIR:     %[[TID:.*]] = "simt_step.dispatch_thread_id"() : () -> i32
// MLIR:     %[[ZERO_EQ:.*]] = arith.constant 0 : i32
// MLIR:     %[[EQ:.*]] = arith.cmpi eq, %[[TID]], %[[ZERO_EQ]] : i32
// MLIR:     %[[ALL:.*]] = simt_step.wave_all(%[[EQ]])
// MLIR:     %[[ZERO_NE:.*]] = arith.constant 0 : i32
// MLIR:     %[[NE:.*]] = arith.cmpi ne, %[[TID]], %[[ZERO_NE]] : i32
// MLIR:     %[[ANY:.*]] = simt_step.wave_any(%[[NE]])
// MLIR:     %[[LANE:.*]] = simt_step.lane_id
// MLIR:     %[[LANE32:.*]] = arith.index_cast %[[LANE]] : index to i32
// MLIR:     %[[AND1:.*]] = "simt_step.if"(%[[ALL]]) ({
// MLIR:       "simt_step.yield"(%[[ANY]]) : (i1) -> ()
// MLIR:     %[[AND2:.*]] = "simt_step.if"(%[[AND1]]) ({
// MLIR:       %[[ZERO_LANE:.*]] = arith.constant 0 : i32
// MLIR:       %[[IS_LANE0:.*]] = arith.cmpi eq, %[[LANE32]], %[[ZERO_LANE]] : i32
// MLIR:       "simt_step.yield"(%[[IS_LANE0]]) : (i1) -> ()
// MLIR:     "simt_step.if"(%[[AND2]]) ({
// MLIR-NEXT:  "simt_step.return"() : () -> ()
// MLIR-NEXT: }, {
// MLIR-NEXT: }) : (i1) -> ()
// MLIR-NEXT: return
