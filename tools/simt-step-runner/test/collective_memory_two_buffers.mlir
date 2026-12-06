// Under --collective-mem, one call site passes buffer 0 for lanes 0-1 and
// buffer 1 for lanes 2-3 (through a select). The helper's store and main's
// load must use each lane's own buffer, so one collective touches two
// buffers.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 0
// MEMORY: buf0[1] = 1
// MEMORY: buf1[2] = 2
// MEMORY: buf1[3] = 3
// MEMORY: buf0[10] = 0
// MEMORY: buf0[11] = 1
// MEMORY: buf0[12] = 2
// MEMORY: buf0[13] = 3
module {
  func.func @helper(%b: !simt_step.resource<Global, i32>, %tid: i32) {
    "simt_step.buffer.store"(%b, %tid, %tid) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%b0: !simt_step.resource<Global, i32>, %b1: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c2 = arith.constant 2 : i32
    %c10 = arith.constant 10 : i32
    %lt = arith.cmpi slt, %tid, %c2 : i32
    %b = arith.select %lt, %b0, %b1 : !simt_step.resource<Global, i32>
    func.call @helper(%b, %tid) : (!simt_step.resource<Global, i32>, i32) -> ()
    %v = "simt_step.buffer.load"(%b, %tid) : (!simt_step.resource<Global, i32>, i32) -> i32
    %o = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%b0, %o, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
