// Under --collective-mem, the lanes store their id to buf0[0] from inside a
// helper, then load it in main. Inside the helper the store's resource
// operand is the helper's own parameter; the store must still write main's
// buffer, so lane 3 wins and every lane loads 3. It used to abort with
// "buffer.load: missing value at index". The helper takes the buffer as its
// second parameter, so a write under the helper's own parameter would show
// up as buf1 and fail the comparison even without the load.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 3
// MEMORY: buf0[10] = 3
// MEMORY: buf0[11] = 3
// MEMORY: buf0[12] = 3
// MEMORY: buf0[13] = 3
module {
  func.func @helper(%tid: i32, %buf: !simt_step.resource<Global, i32>) {
    %c0 = arith.constant 0 : i32
    "simt_step.buffer.store"(%buf, %c0, %tid) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c10 = arith.constant 10 : i32
    func.call @helper(%tid, %buf) : (i32, !simt_step.resource<Global, i32>) -> ()
    %v = "simt_step.buffer.load"(%buf, %c0) : (!simt_step.resource<Global, i32>, i32) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
