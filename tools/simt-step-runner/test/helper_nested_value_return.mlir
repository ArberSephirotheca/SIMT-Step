// simt-hlsl-import output for tools/simt-hlsl-import/test/helper_value_return.hlsl.
// firstAtLeast returns from inside its loop with simt_step.return and a value,
// and classify returns from switch cases the same way; each value must reach
// the caller's func.call result.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf1[0] = 3
// MEMORY: buf1[1] = 2
// MEMORY: buf1[2] = 1
// MEMORY: buf1[3] = 0
// MEMORY: buf1[4] = 10
// MEMORY: buf1[5] = 11
// MEMORY: buf1[6] = 12
// MEMORY: buf1[7] = 12
module {
  func.func @main(%arg0: i32, %arg1: !simt_step.resource<Global, i32>) attributes {simt.num_threads = array<i64: 4, 1, 1>} {
    %0 = "simt_step.dispatch_thread_id"() : () -> i32
    %c3_i32 = arith.constant 3 : i32
    %1 = call @firstAtLeast(%0, %c3_i32, %arg1) : (i32, i32, !simt_step.resource<Global, i32>) -> i32
    "simt_step.buffer.store"(%arg1, %0, %1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    %2 = call @classify(%0, %arg1) : (i32, !simt_step.resource<Global, i32>) -> i32
    %c4_i32 = arith.constant 4 : i32
    %3 = arith.addi %0, %c4_i32 : i32
    "simt_step.buffer.store"(%arg1, %3, %2) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @firstAtLeast(%arg0: i32, %arg1: i32, %arg2: !simt_step.resource<Global, i32>) -> i32 {
    %c0_i32 = arith.constant 0 : i32
    %0 = "simt_step.loop"(%c0_i32) ({
    ^bb0(%arg3: i32):
      %c8_i32 = arith.constant 8 : i32
      %1 = arith.cmpi slt, %arg3, %c8_i32 : i32
      "simt_step.condition"(%1, %arg3) : (i1, i32) -> ()
    }, {
    ^bb0(%arg3: i32):
      %1 = arith.addi %arg3, %arg0 : i32
      %2 = arith.cmpi sge, %1, %arg1 : i32
      %3 = "simt_step.if"(%2) ({
        "simt_step.return"(%arg3) : (i32) -> ()
      }, {
        "simt_step.yield"(%arg3) : (i32) -> ()
      }) : (i1) -> i32
      %c1_i32 = arith.constant 1 : i32
      %4 = arith.addi %3, %c1_i32 : i32
      "simt_step.yield"(%4) : (i32) -> ()
    }) : (i32) -> i32
    %c100_i32 = arith.constant 100 : i32
    return %c100_i32 : i32
  }
  func.func @classify(%arg0: i32, %arg1: !simt_step.resource<Global, i32>) -> i32 {
    "simt_step.switch"(%arg0) ({
      %c10_i32 = arith.constant 10 : i32
      %true = arith.constant true
      "simt_step.if"(%true) ({
        "simt_step.return"(%c10_i32) : (i32) -> ()
      }, {
      }) : (i1) -> ()
      "simt_step.yield"() {fallthrough = false} : () -> ()
    ^bb1:  // no predecessors
      %c1_i32 = arith.constant 1 : i32
      %0 = arith.cmpi eq, %arg0, %c1_i32 : i32
      "simt_step.if"(%0) ({
        %c11_i32 = arith.constant 11 : i32
        "simt_step.return"(%c11_i32) : (i32) -> ()
      }, {
      }) : (i1) -> ()
      "simt_step.yield"() {fallthrough = true} : () -> ()
    ^bb2:  // no predecessors
      "simt_step.yield"() {fallthrough = false} : () -> ()
    }) {case_values = array<i64: 0, 1>, default_index = 2 : i64} : (i32) -> ()
    %c12_i32 = arith.constant 12 : i32
    return %c12_i32 : i32
  }
}

