// All lanes run 3 iterations. Each iteration calls a helper with a wave op,
// lane i continues in iteration i, and the other lanes call the helper again.
// A lane that continues must stop being expected in the helper root that the
// other lanes open later in that iteration, or that helper's wave op waits
// for the lane while the lane waits in the next iteration. The second count
// is 3 in every iteration; lane 3 never continues.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 4
// MEMORY: buf0[20] = 4
// MEMORY: buf0[21] = 4
// MEMORY: buf0[22] = 4
// MEMORY: buf0[23] = 4
// MEMORY: buf0[24] = 4
// MEMORY: buf0[25] = 4
// MEMORY: buf0[26] = 4
// MEMORY: buf0[27] = 4
// MEMORY: buf0[28] = 4
// MEMORY: buf0[29] = 4
// MEMORY: buf0[30] = 4
// MEMORY: buf0[31] = 4
// MEMORY: buf0[41] = 3
// MEMORY: buf0[42] = 3
// MEMORY: buf0[43] = 3
// MEMORY: buf0[44] = 3
// MEMORY: buf0[46] = 3
// MEMORY: buf0[47] = 3
// MEMORY: buf0[48] = 3
// MEMORY: buf0[49] = 3
// MEMORY: buf0[51] = 3
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %slot: i32) {
    %true = arith.constant true
    %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    "simt_step.buffer.store"(%buf, %slot, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %c20 = arith.constant 20 : i32
    %c40 = arith.constant 40 : i32
    %true = arith.constant true
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c3 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %nx = arith.addi %i, %c1 : i32
      %row = arith.muli %i, %c4 : i32
      %s0 = arith.addi %row, %tid : i32
      %sa = arith.addi %s0, %c20 : i32
      %sb = arith.addi %s0, %c40 : i32
      func.call @helper(%buf, %sa) : (!simt_step.resource<Global, i32>, i32) -> ()
      %skip = arith.cmpi eq, %i, %tid : i32
      "simt_step.if"(%skip) ({
        "simt_step.continue"(%nx) : (i32) -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      func.call @helper(%buf, %sb) : (!simt_step.resource<Global, i32>, i32) -> ()
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
