// Two iterations; in each, lanes 0-2 enter an if, lane 2 breaks out of the
// loop in the first iteration, and lanes 0-1 run two wave ops and store 1.
// When lane 2's break releases the first wave op for an earlier lane, that
// lane has run it, so a lane that enters later must not wait for it there.
// This covers the release in shrinkExpectedForLoopLane. The failure needs a
// rare order, so this test runs 100 seeds; collective-cf cannot reach it.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent sync-cf
// SEEDS: 100
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 1
// MEMORY: buf0[2] = 1
// MEMORY: buf0[3] = 1
// MEMORY: buf0[10] = 1
// MEMORY: buf0[11] = 1
// MEMORY: buf0[14] = 1
// MEMORY: buf0[15] = 1
// MEMORY: buf0[30] = 1
// MEMORY: buf0[31] = 1
// MEMORY: buf0[34] = 1
// MEMORY: buf0[35] = 1
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %c30 = arith.constant 30 : i32
    %true = arith.constant true
    %is2 = arith.cmpi eq, %tid, %c2 : i32
    %lt3 = arith.cmpi slt, %tid, %c3 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c2 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %nx = arith.addi %i, %c1 : i32
      %i0 = arith.cmpi eq, %i, %c0 : i32
      %lv = arith.andi %is2, %i0 : i1
      "simt_step.if"(%lt3) ({
        "simt_step.if"(%lv) ({
          "simt_step.break"(%nx) : (i32) -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        %w1 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %w2 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %row = arith.muli %i, %c4 : i32
        %b = arith.addi %row, %tid : i32
        %s1 = arith.addi %b, %c10 : i32
        %s2 = arith.addi %b, %c30 : i32
        "simt_step.buffer.store"(%buf, %s1, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.buffer.store"(%buf, %s2, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    "simt_step.buffer.store"(%buf, %tid, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
