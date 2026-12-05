// Lane 1 continues the loop from inside case 0, whose other lanes fall through
// into the default case. The continuing lane must leave both cases, so the
// collectives there count only lanes 0, 2 and 3, and it must rejoin for the
// next iteration and after the loop.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// MEMORY: buf0[0] = 3
// MEMORY: buf0[2] = 3
// MEMORY: buf0[3] = 3
// MEMORY: buf0[8] = 3
// MEMORY: buf0[10] = 3
// MEMORY: buf0[11] = 3
// MEMORY: buf0[50] = 3
// MEMORY: buf0[52] = 3
// MEMORY: buf0[53] = 3
// MEMORY: buf0[58] = 3
// MEMORY: buf0[60] = 3
// MEMORY: buf0[61] = 3
// MEMORY: buf0[70] = 4
// MEMORY: buf0[71] = 4
// MEMORY: buf0[72] = 4
// MEMORY: buf0[73] = 4
// MEMORY: buf0[100] = 3
// MEMORY: buf0[102] = 3
// MEMORY: buf0[103] = 3
// MEMORY: buf0[108] = 3
// MEMORY: buf0[110] = 3
// MEMORY: buf0[111] = 3
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c4 = arith.constant 4 : i32
    %c5 = arith.constant 5 : i32
    %c8 = arith.constant 8 : i32
    %c10 = arith.constant 10 : i32
    %c20 = arith.constant 20 : i32
    %c30 = arith.constant 30 : i32
    %c40 = arith.constant 40 : i32
    %c50 = arith.constant 50 : i32
    %c60 = arith.constant 60 : i32
    %c70 = arith.constant 70 : i32
    %c100 = arith.constant 100 : i32
    %true = arith.constant true
    %is0 = arith.cmpi eq, %tid, %c0 : i32
    %is1 = arith.cmpi eq, %tid, %c1 : i32
    %is2 = arith.cmpi eq, %tid, %c2 : i32
    %is3 = arith.cmpi eq, %tid, %c3 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c2 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %row = arith.muli %i, %c8 : i32
      %slot = arith.addi %row, %tid : i32
      %nx = arith.addi %i, %c1 : i32
      "simt_step.switch"(%c0) ({
      ^bb0:
        "simt_step.if"(%is0) ({
          "simt_step.yield"() : () -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        "simt_step.if"(%is1) ({
          "simt_step.continue"(%nx) : (i32) -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        %a = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ia = arith.addi %c100, %slot : i32
        "simt_step.buffer.store"(%buf, %ia, %a) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = true} : () -> ()
      ^bb1:
        %b = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ib = arith.addi %c50, %slot : i32
        "simt_step.buffer.store"(%buf, %ib, %b) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = false} : () -> ()
      }) {case_values = array<i64: 0>, default_index = 1 : i64} : (i32) -> ()
      %e = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      "simt_step.buffer.store"(%buf, %slot, %e) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %f = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %iff = arith.addi %c70, %tid : i32
    "simt_step.buffer.store"(%buf, %iff, %f) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
