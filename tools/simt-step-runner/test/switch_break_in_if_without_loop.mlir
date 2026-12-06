// The switch from tools/simt-hlsl-import/test/switch_if_break.hlsl, with no
// enclosing loop. Lanes 0 and 2 enter case 0, lane 2 breaks from inside an if,
// and lane 0 falls through into case 1. Expected: 12, 10, 1, 7.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 12
// MEMORY: buf0[1] = 10
// MEMORY: buf0[2] = 1
// MEMORY: buf0[3] = 7
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %r = "simt_step.switch"(%tid, %c0) ({
    ^bb0(%a: i32):
      "simt_step.yield"(%a) {fallthrough = true} : (i32) -> ()
    ^bb1(%b: i32):
      %c1 = arith.constant 1 : i32
      %c2 = arith.constant 2 : i32
      %is2 = arith.cmpi eq, %tid, %c2 : i32
      "simt_step.if"(%is2) ({
        "simt_step.break"(%c1) : (i32) -> ()
      }, {
      }) : (i1) -> ()
      "simt_step.yield"(%c2) {fallthrough = true} : (i32) -> ()
    ^bb2(%c: i32):
      %c10 = arith.constant 10 : i32
      %s = arith.addi %c, %c10 : i32
      "simt_step.yield"(%s) {fallthrough = false} : (i32) -> ()
    ^bb3(%d: i32):
      %c7 = arith.constant 7 : i32
      "simt_step.yield"(%c7) {fallthrough = false} : (i32) -> ()
    }) {case_values = array<i64: 0, 2, 1>, default_index = 3 : i64} : (i32, i32) -> i32
    "simt_step.buffer.store"(%buf, %tid, %r) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
