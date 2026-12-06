// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/loop_in_if_then_assign.mlir

RWBuffer<int> outBuf;
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  uint acc = 0;
  if (tid != 3) {
    for (uint i = 0; i < 4; ++i) {
      if (i == tid)
        return;
      acc = acc + 1;
    }
    acc = acc + 100;
  }
  outBuf[tid] = acc + 1000;
}
