// main calls h1. Lane 0 returns from h1 early, and the other lanes call h2,
// which has a wave op, from h1. Lane 0 must stop being expected in the h2 root
// that the other lanes open, or h2's wave op waits for lane 0 while lane 0
// waits at the wave op after the call. h2 counts 3.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 4
// MEMORY: buf0[21] = 3
// MEMORY: buf0[22] = 3
// MEMORY: buf0[23] = 3
module {
  func.func @h2(%buf: !simt_step.resource<Global, i32>, %slot: i32) {
    %true = arith.constant true
    %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    "simt_step.buffer.store"(%buf, %slot, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @h1(%buf: !simt_step.resource<Global, i32>, %tid: i32, %slot: i32) {
    %c0 = arith.constant 0 : i32
    %is0 = arith.cmpi eq, %tid, %c0 : i32
    "simt_step.if"(%is0) ({
      "simt_step.return"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    func.call @h2(%buf, %slot) : (!simt_step.resource<Global, i32>, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c10 = arith.constant 10 : i32
    %c20 = arith.constant 20 : i32
    %true = arith.constant true
    %slot = arith.addi %tid, %c20 : i32
    func.call @h1(%buf, %tid, %slot) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
