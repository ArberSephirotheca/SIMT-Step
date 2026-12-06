// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/nested_for_loops.mlir

RWBuffer<int> gOut : register(u0);
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  int acc = 0;
  for (uint i = 0; i < 3; ++i) {
    for (uint j = 0; j < i + tid; ++j) {
      if (j == 2)
        break;
      if (j == 0)
        continue;
      acc = acc + 1;
    }
    acc = acc + 10;
  }
  gOut[tid] = acc;
}
