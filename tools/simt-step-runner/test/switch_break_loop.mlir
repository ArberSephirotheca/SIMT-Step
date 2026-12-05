// A break out of a switch, from inside an if, in a loop whose lanes run a
// different number of iterations. The breaking lane (lane 0) must skip the rest
// of its case, the collective in the case must count only lane 2, and every
// lane must reach the collective after the switch in each iteration it runs.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// MEMORY: buf0[0] = 4
// MEMORY: buf0[1] = 4
// MEMORY: buf0[2] = 4
// MEMORY: buf0[3] = 4
// MEMORY: buf0[5] = 2
// MEMORY: buf0[7] = 2
// MEMORY: buf0[9] = 2
// MEMORY: buf0[11] = 2
// MEMORY: buf0[102] = 1
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c100 = arith.constant 100 : i32
    %true = arith.constant true
    %sel = arith.remsi %tid, %c2 : i32
    %isOdd = arith.cmpi eq, %sel, %c1 : i32
    %n = arith.select %isOdd, %c3, %c1 : i32
    %isLane0 = arith.cmpi eq, %tid, %c0 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %n : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      "simt_step.switch"(%sel) ({
      ^bb0:
        "simt_step.if"(%isLane0) ({
          "simt_step.break"() : () -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        %inCase = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %slotA = arith.addi %c100, %tid : i32
        "simt_step.buffer.store"(%buf, %slotA, %inCase) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = false} : () -> ()
      ^bb1:
        "simt_step.yield"() {fallthrough = false} : () -> ()
      }) {case_values = array<i64: 0>, default_index = 1 : i64} : (i32) -> ()
      %after = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      %row = arith.muli %i, %c4 : i32
      %slot = arith.addi %row, %tid : i32
      "simt_step.buffer.store"(%buf, %slot, %after) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    return
  }
}
