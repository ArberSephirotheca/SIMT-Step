// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/switch_computed_selector_in_loop.mlir

RWBuffer<int> outBuf;
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  uint acc = 0;
  for (uint i = 0; i < 2; ++i) {
    switch (tid & 1) {
    case 0:
      acc = acc + 5;
      break;
    default:
      break;
    }
  }
  outBuf[tid] = acc;
}
