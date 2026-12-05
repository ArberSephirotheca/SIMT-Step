// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/switch_case_cond_return.mlir

RWBuffer<int> outBuf;

[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  outBuf[tid] = 0;
  switch (tid & 1) {
  case 0:
    if (tid == 2)
      return;
    outBuf[tid] = 5;
  case 1:
    outBuf[tid] = outBuf[tid] + 1;
    break;
  default:
    break;
  }
}
