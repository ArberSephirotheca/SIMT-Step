// Known defect 1 (Design.md) under --sync-cf. A generated program, not
// reduced yet.
//
// simt-step-runner --lanes=4 --subgroup-width=4 --sync-cf --random-schedule
//   --schedule-seed=N <this file>
// deadlocks on 2 of seeds 1-100 at aee5ad186, for example seed 8: lane 0
// waits at the inner loop's if barrier in iteration 0 for lane 2, while lane
// 2 waits at the same barrier in iteration 2 for lane 0.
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
    %c200 = arith.constant 200 : i32
    %c300 = arith.constant 300 : i32
    %c400 = arith.constant 400 : i32
    %c500 = arith.constant 500 : i32
    %sel = arith.remsi %tid, %c2 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c2 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %row = arith.muli %i, %c8 : i32
      %slot = arith.addi %row, %tid : i32
      %i1 = arith.cmpi eq, %i, %c1 : i32
      %sbrk = arith.andi %i1, %is2 : i1
      "simt_step.switch"(%sel) ({
      ^bb0:
        %q = "simt_step.loop"(%c0) ({
        ^bb0(%j: i32):
          %jc = arith.cmpi slt, %j, %c3 : i32
          "simt_step.condition"(%jc, %j) : (i1, i32) -> ()
        }, {
        ^bb0(%j: i32):
          %jt = arith.cmpi eq, %j, %tid : i32
          "simt_step.if"(%jt) ({
            "simt_step.break"(%j) : (i32) -> ()
          }, {
            "simt_step.yield"() : () -> ()
          }) : (i1) -> ()
          %jw = "simt_step.wave_count_bits"(%true) : (i1) -> i32
          %jn = arith.addi %j, %c1 : i32
          "simt_step.yield"(%jn) : (i32) -> ()
        }) : (i32) -> i32
        %a = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ia = arith.addi %c100, %slot : i32
        "simt_step.buffer.store"(%buf, %ia, %a) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.if"(%sbrk) ({
          "simt_step.break"() : () -> ()
        }, {
          "simt_step.yield"() : () -> ()
        }) : (i1) -> ()
        %b = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ib = arith.addi %c200, %slot : i32
        "simt_step.buffer.store"(%buf, %ib, %b) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = true} : () -> ()
      ^bb1:
        %c = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %ic = arith.addi %c300, %slot : i32
        "simt_step.buffer.store"(%buf, %ic, %c) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.switch"(%tid) ({
        ^bb0:
          "simt_step.if"(%true) ({
            "simt_step.break"() : () -> ()
          }, {
            "simt_step.yield"() : () -> ()
          }) : (i1) -> ()
          "simt_step.yield"() {fallthrough = true} : () -> ()
        ^bb1:
          %d = "simt_step.wave_count_bits"(%true) : (i1) -> i32
          %id = arith.addi %c400, %slot : i32
          "simt_step.buffer.store"(%buf, %id, %d) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
          "simt_step.yield"() {fallthrough = false} : () -> ()
        }) {case_values = array<i64: 1>, default_index = 1 : i64} : (i32) -> ()
        %f = "simt_step.wave_count_bits"(%true) : (i1) -> i32
        %iff = arith.addi %c500, %slot : i32
        "simt_step.buffer.store"(%buf, %iff, %f) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
        "simt_step.yield"() {fallthrough = false} : () -> ()
      }) {case_values = array<i64: 0>, default_index = 1 : i64} : (i32) -> ()
      %e = "simt_step.wave_count_bits"(%true) : (i1) -> i32
      "simt_step.buffer.store"(%buf, %slot, %e) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    return
  }
}
