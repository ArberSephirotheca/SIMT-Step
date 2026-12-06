// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/helper_early_return.mlir

RWBuffer<int> outBuf;
void helper(uint tid) {
  if (tid == 0)
    return;
  outBuf[tid] = 3;
}
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  helper(tid);
  outBuf[tid] = outBuf[tid] + 1;
}
