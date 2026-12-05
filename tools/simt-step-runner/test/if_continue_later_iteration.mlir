// Lane 1 continues from an if nested in another if, but only in iteration 1.
// From iteration 1 on, the outer if's then-block gets a sequence id equal to
// the next iteration's, and the continuing lane used to stay in it, so the
// collective there waited for it forever. The lane must leave the iteration,
// and every lane must meet again in iteration 2 and after the loop. Under the
// independent policy the collective in the if counts only the lanes that
// entered before it completed (see Design.md), so that policy is not listed.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: collective-cf sync-cf
// MEMORY: buf0[0] = 4
// MEMORY: buf0[1] = 4
// MEMORY: buf0[2] = 4
// MEMORY: buf0[3] = 4
// MEMORY: buf0[4] = 3
// MEMORY: buf0[6] = 3
// MEMORY: buf0[7] = 3
// MEMORY: buf0[8] = 4
// MEMORY: buf0[9] = 4
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[50] = 4
// MEMORY: buf0[51] = 4
// MEMORY: buf0[52] = 4
// MEMORY: buf0[53] = 4
// MEMORY: buf0[100] = 4
// MEMORY: buf0[101] = 4
// MEMORY: buf0[102] = 4
// MEMORY: buf0[103] = 4
// MEMORY: buf0[104] = 3
// MEMORY: buf0[106] = 3
// MEMORY: buf0[107] = 3
// MEMORY: buf0[108] = 4
// MEMORY: buf0[109] = 4
// MEMORY: buf0[110] = 4
// MEMORY: buf0[111] = 4
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c50 = arith.constant 50 : i32
    %c100 = arith.constant 100 : i32
    %true = arith.constant true
    %isLane1 = arith.cmpi eq, %tid, %c1 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c3 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %row = arith.muli %i, %c4 : i32
      %slot = arith.addi %row, %tid : i32
      %nx = arith.addi %i, %c1 : i32
      %isIter1 = arith.cmpi eq, %i, %c1 : i32
      %leave = arith.andi %isLane1, %isIter1 : i1
      "simt_step.if"(%true) ({
        "simt_step.if"(%leave) ({
          "simt_step.continue"(%nx) : (i32) -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        %a = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ia = arith.addi %c100, %slot : i32
        "simt_step.buffer.store"(%buf, %ia, %a) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %e = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      "simt_step.buffer.store"(%buf, %slot, %e) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %f = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %iff = arith.addi %c50, %tid : i32
    "simt_step.buffer.store"(%buf, %iff, %f) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
