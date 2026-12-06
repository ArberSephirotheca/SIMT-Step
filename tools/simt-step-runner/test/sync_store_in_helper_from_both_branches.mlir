// Under --sync-mem, lanes 0-1 call a helper that stores from the then branch
// and lanes 2-3 from the else branch. The two calls are two instances of the
// store, so they must not share one sync point: keyed by the op alone, each
// waited for lanes of the other instance.
//
// ARGS: --lanes=4 --subgroup-width=4 --sync-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[10] = 1
// MEMORY: buf0[11] = 1
// MEMORY: buf0[22] = 2
// MEMORY: buf0[23] = 2
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %slot: i32, %v: i32) {
    "simt_step.buffer.store"(%buf, %slot, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c10 = arith.constant 10 : i32
    %c20 = arith.constant 20 : i32
    %lt2 = arith.cmpi slt, %tid, %c2 : i32
    "simt_step.if"(%lt2) ({
      %s = arith.addi %c10, %tid : i32
      func.call @helper(%buf, %s, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      %s2 = arith.addi %c20, %tid : i32
      func.call @helper(%buf, %s2, %c2) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    return
  }
}
