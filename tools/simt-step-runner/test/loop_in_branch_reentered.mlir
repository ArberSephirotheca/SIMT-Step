// Lanes 0-1 run a loop of tid + 1 iterations in the then branch and lanes
// 2-3 a loop of 4 - tid iterations in the else branch; each loop body runs a
// wave op, and a wave op follows the loop in each branch and after the if.
// Under the independent and sync-cf policies a lane can finish the loop, and
// its frame be popped, before the other lane of its branch arrives; the late
// lane's new loop instance must not wait for the lane that already left the
// loop. The counts in the branches depend on the schedule, so each branch
// stores 1. The failure needs a rare order, so this test runs 60 seeds.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 60
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 4
// MEMORY: buf0[30] = 1
// MEMORY: buf0[31] = 1
// MEMORY: buf0[32] = 1
// MEMORY: buf0[33] = 1
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %c30 = arith.constant 30 : i32
    %cm1 = arith.constant -1 : i32
    %true = arith.constant true
    %lt2 = arith.cmpi slt, %tid, %c2 : i32
    %n1 = arith.addi %tid, %c1 : i32
    %ntid = arith.muli %tid, %cm1 : i32
    %n2 = arith.addi %c4, %ntid : i32
    "simt_step.if"(%lt2) ({
      %r = "simt_step.loop"(%c0) ({
      ^bb0(%i: i32):
        %cond = arith.cmpi slt, %i, %n1 : i32
        "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
      }, {
      ^bb0(%i: i32):
        %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %nx = arith.addi %i, %c1 : i32
        "simt_step.yield"(%nx) : (i32) -> ()
      }) : (i32) -> i32
      %w2 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      %s = arith.addi %tid, %c30 : i32
      "simt_step.buffer.store"(%buf, %s, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      %r = "simt_step.loop"(%c0) ({
      ^bb0(%i: i32):
        %cond = arith.cmpi slt, %i, %n2 : i32
        "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
      }, {
      ^bb0(%i: i32):
        %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %nx = arith.addi %i, %c1 : i32
        "simt_step.yield"(%nx) : (i32) -> ()
      }) : (i32) -> i32
      %w2 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      %s = arith.addi %tid, %c30 : i32
      "simt_step.buffer.store"(%buf, %s, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
