// MLIR-LABEL: module {
// MLIR:   func.func @main(%{{.*}}: vector<3xi32>, %{{.*}}: vector<3xi32>, %{{.*}}: i32, %{{.*}}: vector<3xi32>) attributes {simt.num_threads = array<i64: 2, 3, 4>} {
// MLIR:     %[[LOCAL:.*]] = simt_step.group_thread_id : vector<3xi32>
// MLIR:     %[[GROUP:.*]] = simt_step.group_id : vector<3xi32>
// MLIR:     %[[INDEX:.*]] = simt_step.group_index : i32
// MLIR:     %[[DISPATCH:.*]] = "simt_step.dispatch_thread_id"() : () -> vector<3xi32>
// MLIR:     %[[LX:.*]] = vector.extract %[[LOCAL]][0] : i32 from vector<3xi32>
// MLIR:     %[[GY:.*]] = vector.extract %[[GROUP]][1] : i32 from vector<3xi32>
// MLIR:     %[[SUM1:.*]] = arith.addi %[[LX]], %[[GY]] : i32
// MLIR:     %[[SUM2:.*]] = arith.addi %[[SUM1]], %[[INDEX]] : i32
// MLIR:     %[[DZ:.*]] = vector.extract %[[DISPATCH]][2] : i32 from vector<3xi32>
// MLIR:     %[[GUARD:.*]] = arith.addi %[[SUM2]], %[[DZ]] : i32
// MLIR:     %[[ZERO:.*]] = arith.constant 0 : i32
// MLIR:     %[[COND:.*]] = arith.cmpi eq, %[[GUARD]], %[[ZERO]] : i32
// MLIR:     "simt_step.if"(%[[COND]]) ({
// MLIR-NEXT:  "simt_step.return"() : () -> ()
// MLIR-NEXT: }, {
// MLIR-NEXT: }) : (i1) -> ()
// MLIR-NEXT: return
