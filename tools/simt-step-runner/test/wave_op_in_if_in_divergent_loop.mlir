// Lane t runs 4 - t iterations; each iteration runs a wave op inside an if.
// When an instance of that wave op has completed and still holds results,
// every late lane must join the same next instance: each late lane opened an
// instance of its own, and two late lanes then waited for each other. The
// counts inside the loop depend on the schedule, so only the count after the
// loop is stored.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 4
// MEMORY: buf0[1] = 4
// MEMORY: buf0[2] = 4
// MEMORY: buf0[3] = 4
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c4 = arith.constant 4 : i32
    %cm1 = arith.constant -1 : i32
    %true = arith.constant true
    %ntid = arith.muli %tid, %cm1 : i32
    %n = arith.addi %c4, %ntid : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %n : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      "simt_step.if"(%true) ({
        %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        "simt_step.yield"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    "simt_step.buffer.store"(%buf, %tid, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
