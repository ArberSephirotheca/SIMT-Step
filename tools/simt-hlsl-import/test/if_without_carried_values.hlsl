// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/if_without_carried_values.mlir

RWBuffer<int> outBuf;
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  if (tid >= 1) {
    uint y = tid + 1;
  }
  outBuf[tid] = 5;
}
