// Lanes 0-2 call a helper from an if; lane 2 returns from the helper early,
// and lanes 0-1 run two wave ops there and store 1. When lane 2's return
// releases the first wave op for an earlier lane, that lane has run it, so a
// lane that enters later must not wait for it there. This covers the release
// in shrinkExpectedForSubtree. The counts inside the if depend on the
// schedule, so only the final count is stored. The failure needs a rare
// order, so this test runs 100 seeds; collective-cf cannot reach it.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent sync-cf
// SEEDS: 100
// MEMORY: buf0[0] = 4
// MEMORY: buf0[1] = 4
// MEMORY: buf0[2] = 4
// MEMORY: buf0[3] = 4
// MEMORY: buf0[10] = 1
// MEMORY: buf0[11] = 1
// MEMORY: buf0[30] = 1
// MEMORY: buf0[31] = 1
// MEMORY: buf0[50] = 1
// MEMORY: buf0[51] = 1
// MEMORY: buf0[52] = 1
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %tid: i32, %slot: i32) {
    %c2 = arith.constant 2 : i32
    %c20 = arith.constant 20 : i32
    %true = arith.constant true
    %is2 = arith.cmpi eq, %tid, %c2 : i32
    "simt_step.if"(%is2) ({
      "simt_step.return"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    %w1 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %w2 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %c1 = arith.constant 1 : i32
    %s2 = arith.addi %slot, %c20 : i32
    "simt_step.buffer.store"(%buf, %slot, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    "simt_step.buffer.store"(%buf, %s2, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %c20 = arith.constant 20 : i32
    %c30 = arith.constant 30 : i32
    %c40 = arith.constant 40 : i32
    %c50 = arith.constant 50 : i32
    %true = arith.constant true
    %lt3 = arith.cmpi slt, %tid, %c3 : i32
    "simt_step.if"(%lt3) ({
      %slot = arith.addi %tid, %c10 : i32
      func.call @helper(%buf, %tid, %slot) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %w3 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      %s3 = arith.addi %tid, %c50 : i32
      "simt_step.buffer.store"(%buf, %s3, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    "simt_step.buffer.store"(%buf, %tid, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
