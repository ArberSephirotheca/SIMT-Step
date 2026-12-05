// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/early_return.mlir

RWBuffer<int> outBuf;

[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  if (tid == 0)
    return;
  outBuf[tid] = 1;
}
