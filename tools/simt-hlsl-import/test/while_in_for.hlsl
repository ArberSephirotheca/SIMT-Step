// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/while_in_for.mlir

RWBuffer<int> gOut : register(u0);
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  int acc = 0;
  for (uint i = 0; i < 2; ++i) {
    uint k = 0;
    while (k < tid) {
      acc = acc + 1;
      k = k + 1;
    }
  }
  gOut[tid] = acc;
}
