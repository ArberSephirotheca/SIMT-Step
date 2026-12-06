// Lanes 0-2 enter an if; lane 2 returns from inside it, and lanes 0-1 then run
// two wave ops and store 1. Under the independent and sync-cf policies the
// lanes enter one at a time: when lane 2's return releases the first wave op
// for an earlier lane, that lane has run it, so a lane that enters later must
// not wait for it there while it waits at the second wave op. The counts
// depend on the schedule, so they are not stored. The failure needs a rare
// order, so this test runs 100 seeds; collective-cf cannot reach it.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent sync-cf
// SEEDS: 100
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 1
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %true = arith.constant true
    %lt3 = arith.cmpi slt, %tid, %c3 : i32
    "simt_step.if"(%lt3) ({
      %is2 = arith.cmpi eq, %tid, %c2 : i32
      "simt_step.if"(%is2) ({
        "simt_step.return"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %w1 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      %w2 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      "simt_step.buffer.store"(%buf, %tid, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    return
  }
}
