// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/helper_calls.mlir

RWBuffer<int> gOut : register(u0);
int add(int a, int b) {
  return a + b;
}
void mark(uint slot, int v) {
  for (uint k = 0; k < 2; ++k)
    gOut[slot + 4 * k] = v + k;
}
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  int acc = 0;
  for (uint i = 0; i < 3; ++i) {
    acc = add(acc, i);
    if (tid == i)
      mark(tid, acc);
  }
}
