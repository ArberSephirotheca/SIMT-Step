// Under --sync-mem, lanes 0-2 load, store, load again and store inside an if
// that lane 3 returns from. When lane 3's return releases a sync point for the
// lanes waiting there, those lanes have passed the op, so a later instance of
// it must not wait for them. The failure needs a rare order, so this test runs
// 60 seeds.
//
// ARGS: --lanes=4 --subgroup-width=4 --sync-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 60
// MEMORY: buf0[0] = 0
// MEMORY: buf0[1] = 3
// MEMORY: buf0[2] = 6
// MEMORY: buf0[10] = 0
// MEMORY: buf0[11] = 3
// MEMORY: buf0[12] = 6
// MEMORY: buf0[100] = 0
// MEMORY: buf0[101] = 3
// MEMORY: buf0[102] = 6
// MEMORY: buf0[103] = 9
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %c100 = arith.constant 100 : i32
    %ro = arith.addi %tid, %c100 : i32
    %t3 = arith.muli %tid, %c3 : i32
    "simt_step.buffer.store"(%buf, %ro, %t3) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    %lt4 = arith.cmpi slt, %tid, %c4 : i32
    "simt_step.if"(%lt4) ({
      %is3 = arith.cmpi eq, %tid, %c3 : i32
      "simt_step.if"(%is3) ({
        "simt_step.return"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %v = "simt_step.buffer.load"(%buf, %ro) : (!simt_step.resource<Global, i32>, i32) -> i32
      "simt_step.buffer.store"(%buf, %tid, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %w = "simt_step.buffer.load"(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> i32
      %s = arith.addi %tid, %c10 : i32
      "simt_step.buffer.store"(%buf, %s, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    return
  }
}
