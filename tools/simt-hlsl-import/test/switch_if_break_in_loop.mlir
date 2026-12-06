// The switch from switch_if_break.hlsl inside a one-iteration loop, where a
// break in an if always verified. Case 0 must still fall through into case 1
// for the lanes that do not break: it used to end with fallthrough = false,
// which silently gave lane 0 the value 2 instead of 12.
// MLIR-LABEL: module {
// MLIR:       %{{.*}}:2 = "simt_step.switch"(
// MLIR:       ^bb0(%[[A:.*]]: i32, %[[B:.*]]: i32):
// MLIR-NEXT:    "simt_step.yield"(%[[A]], %[[B]]) {fallthrough = true} : (i32, i32) -> ()
// MLIR:       ^bb1(
// MLIR:         %[[IF:.*]]:2 = "simt_step.if"(
// MLIR-NEXT:      "simt_step.break"(
// MLIR:         }) : (i1) -> (i32, i32)
// MLIR-NEXT:    %[[C2:.*]] = arith.constant 2 : i32
// MLIR-NEXT:    "simt_step.yield"(%[[C2]], %[[IF]]#1) {fallthrough = true} : (i32, i32) -> ()
// MLIR:       ^bb2(
// MLIR:         "simt_step.yield"({{.*}}) {fallthrough = false} : (i32, i32) -> ()
// MLIR:       ^bb3(
// MLIR:         "simt_step.yield"({{.*}}) {fallthrough = false} : (i32, i32) -> ()
// MLIR:       }) {case_values = array<i64: 0, 2, 1>, default_index = 3 : i64}
