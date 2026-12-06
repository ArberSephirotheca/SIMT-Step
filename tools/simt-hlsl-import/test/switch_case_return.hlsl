// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/switch_case_return.mlir

RWBuffer<int> outBuf;
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  outBuf[tid] = 0;
  switch (tid) {
  case 0:
    return;
  case 1:
    outBuf[tid] = 1;
    break;
  default:
    break;
  }
  outBuf[tid] = outBuf[tid] + 10;
}
