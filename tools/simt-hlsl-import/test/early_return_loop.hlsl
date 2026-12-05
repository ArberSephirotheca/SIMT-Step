// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/early_return_loop.mlir

RWBuffer<int> outBuf;

[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  for (uint i = 0; i < 4; ++i) {
    if (i == tid)
      return;
    outBuf[tid] = i;
  }
  outBuf[tid] = 9;
}
