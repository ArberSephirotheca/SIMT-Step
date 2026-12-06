// Lanes 0-6 enter an if, and inside it an if that yields 1 for lane 0 and 2
// for the others; each lane stores the result to its slot. Under --sync-cf,
// a lane that entered the outer if after the inner if's barrier opened
// skipped the inner if, so its result was missing and its store did not run.
//
// ARGS: --lanes=8 --subgroup-width=8
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 2
// MEMORY: buf0[2] = 2
// MEMORY: buf0[3] = 2
// MEMORY: buf0[4] = 2
// MEMORY: buf0[5] = 2
// MEMORY: buf0[6] = 2
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c7 = arith.constant 7 : i32
    %lt7 = arith.cmpi slt, %tid, %c7 : i32
    "simt_step.if"(%lt7) ({
      %is0 = arith.cmpi eq, %tid, %c0 : i32
      %r = "simt_step.if"(%is0) ({
        "simt_step.yield"(%c1) : (i32) -> ()
      }, {
        "simt_step.yield"(%c2) : (i32) -> ()
      }) : (i1) -> i32
      "simt_step.buffer.store"(%buf, %tid, %r) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    return
  }
}
