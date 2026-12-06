// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/case_both_return.mlir

RWBuffer<int> outBuf;
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  outBuf[tid] = 0;
  switch (tid & 1) {
  case 0:
    if (tid == 2)
      return;
    else
      return;
  case 1:
    outBuf[tid] = outBuf[tid] + 1;
    break;
  default:
    break;
  }
  outBuf[tid] = outBuf[tid] + 10;
}
