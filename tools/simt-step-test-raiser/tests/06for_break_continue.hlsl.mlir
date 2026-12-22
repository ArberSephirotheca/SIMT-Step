module {
  func.func @main(%arg0: i32) attributes {simt.num_threads = array<i64: 1, 1, 1>, simt.subgroup_width = 32 : i64} {
    %0 = "simt_step.dispatch_thread_id"() : () -> i32
    %c0_i32 = arith.constant 0 : i32
    %c0_i32_0 = arith.constant 0 : i32
    %1:2 = "simt_step.loop"(%c0_i32, %c0_i32_0) ({
    ^bb0(%arg1: i32, %arg2: i32):
      %c4_i32 = arith.constant 4 : i32
      %2 = arith.cmpi slt, %arg2, %c4_i32 : i32
      "simt_step.condition"(%2, %arg1, %arg2) : (i1, i32, i32) -> ()
    }, {
    ^bb0(%arg1: i32, %arg2: i32):
      %c1_i32 = arith.constant 1 : i32
      %2 = arith.cmpi eq, %arg2, %c1_i32 : i32
      %3:2 = "simt_step.if"(%2) ({
        %c1_i32_2 = arith.constant 1 : i32
        %8 = arith.addi %arg2, %c1_i32_2 : i32
        "simt_step.continue"(%arg1, %8) : (i32, i32) -> ()
      }, {
        "simt_step.yield"(%arg1, %arg2) : (i32, i32) -> ()
      }) : (i1) -> (i32, i32)
      %c3_i32 = arith.constant 3 : i32
      %4 = arith.cmpi eq, %3#1, %c3_i32 : i32
      %5:2 = "simt_step.if"(%4) ({
        "simt_step.break"(%3#0, %3#1) : (i32, i32) -> ()
      }, {
        "simt_step.yield"(%3#0, %3#1) : (i32, i32) -> ()
      }) : (i1) -> (i32, i32)
      %6 = arith.addi %5#0, %5#1 : i32
      %c1_i32_1 = arith.constant 1 : i32
      %7 = arith.addi %5#1, %c1_i32_1 : i32
      "simt_step.yield"(%6, %7) : (i32, i32) -> ()
    }) : (i32, i32) -> (i32, i32)
    return
  }
}

