// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/nested_if_both_return.mlir

RWBuffer<int> outBuf;
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  if (tid >= 1) {
    if (tid == 2)
      return;
    else
      return;
  }
  outBuf[tid] = 5;
}
