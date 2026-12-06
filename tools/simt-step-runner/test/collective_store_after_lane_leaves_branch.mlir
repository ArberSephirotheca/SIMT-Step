// Under --collective-mem, lanes 0-2 enter an if; lane 2 returns from inside
// it, and lanes 0-1 then store 1 to their slot and 2 to the slot 10 higher.
// When lane 2's return releases the first store for an earlier lane, that lane
// has run it, so a lane that enters later must not wait for it there while it
// waits at the second store. The failure needs a rare order, so this test
// runs 100 seeds; collective-cf cannot reach it.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent sync-cf
// SEEDS: 100
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 1
// MEMORY: buf0[10] = 2
// MEMORY: buf0[11] = 2
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c10 = arith.constant 10 : i32
    %lt3 = arith.cmpi slt, %tid, %c3 : i32
    "simt_step.if"(%lt3) ({
      %is2 = arith.cmpi eq, %tid, %c2 : i32
      "simt_step.if"(%is2) ({
        "simt_step.return"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      "simt_step.buffer.store"(%buf, %tid, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %idx = arith.addi %tid, %c10 : i32
      "simt_step.buffer.store"(%buf, %idx, %c2) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    return
  }
}
