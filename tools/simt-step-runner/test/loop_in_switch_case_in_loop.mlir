// An outer loop of 2 iterations runs a switch whose only case holds an inner
// loop of 3 iterations; in the inner body lane 3 runs a wave op in an if and
// continues in iteration 0, and every lane then runs a wave op. Lanes enter
// the case one at a time under the independent policy, so a lane can join the
// inner loop after the others have left its first iteration. The late lane
// must not re-add those lanes to that iteration: the first iteration's blocks
// were set again from the loop's mask once they had emptied, and the late lane
// then waited there for lane 3, which waited for it in iteration 2.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 40
// MEMORY: buf0[3] = 1
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 4
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c3 = arith.constant 3 : i32
    %c10 = arith.constant 10 : i32
    %true = arith.constant true
    %is3 = arith.cmpi eq, %tid, %c3 : i32
    %ro = "simt_step.loop"(%c0) ({
    ^bb0(%k: i32):
      %kc = arith.cmpi slt, %k, %c2 : i32
      "simt_step.condition"(%kc, %k) : (i1, i32) -> ()
    }, {
    ^bb0(%k: i32):
      "simt_step.switch"(%c0) ({
      ^bb0:
      %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c3 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %nx = arith.addi %i, %c1 : i32
      %i0 = arith.cmpi eq, %i, %c0 : i32
      "simt_step.if"(%is3) ({
        %w0 = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        "simt_step.buffer.store"(%buf, %tid, %w0) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.if"(%i0) ({
          "simt_step.continue"(%nx) : (i32) -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        "simt_step.yield"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
      "simt_step.yield"() {fallthrough = false} : () -> ()
      ^bb1:
        "simt_step.yield"() {fallthrough = false} : () -> ()
      }) {case_values = array<i64: 0>, default_index = 1 : i64} : (i32) -> ()
      %kn = arith.addi %k, %c1 : i32
      "simt_step.yield"(%kn) : (i32) -> ()
    }) : (i32) -> i32
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
