// Lane 0 falls from case 0 into case 1 and breaks there, from inside an if.
// It must leave case 1 before the second collective, and never reach the
// default case, into which lanes 1 and 2 fall through. (The switch sits in a
// one-iteration loop, so the break must leave the switch, not the loop.)
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// MEMORY: buf0[0] = 4
// MEMORY: buf0[1] = 4
// MEMORY: buf0[2] = 4
// MEMORY: buf0[3] = 4
// MEMORY: buf0[10] = 1
// MEMORY: buf0[20] = 3
// MEMORY: buf0[21] = 3
// MEMORY: buf0[22] = 3
// MEMORY: buf0[31] = 2
// MEMORY: buf0[32] = 2
// MEMORY: buf0[41] = 3
// MEMORY: buf0[42] = 3
// MEMORY: buf0[43] = 3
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
    %sel0 = arith.select %is0, %c0, %c1 : i32
    %sel = arith.select %is3, %c5, %sel0 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c1 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      "simt_step.switch"(%sel) ({
      ^bb0:
        %z = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %iz = arith.addi %c10, %tid : i32
        "simt_step.buffer.store"(%buf, %iz, %z) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = true} : () -> ()
      ^bb1:
        %a = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ia = arith.addi %c20, %tid : i32
        "simt_step.buffer.store"(%buf, %ia, %a) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.if"(%is0) ({
          "simt_step.break"() : () -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        %b = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ib = arith.addi %c30, %tid : i32
        "simt_step.buffer.store"(%buf, %ib, %b) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = true} : () -> ()
      ^bb2:
        %c = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ic = arith.addi %c40, %tid : i32
        "simt_step.buffer.store"(%buf, %ic, %c) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = false} : () -> ()
      }) {case_values = array<i64: 0, 1>, default_index = 2 : i64} : (i32) -> ()
      %e = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      "simt_step.buffer.store"(%buf, %tid, %e) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    return
  }
}
