// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/helper_value_return.mlir

RWBuffer<int> gOut : register(u0);
int firstAtLeast(uint tid, uint limit) {
  for (uint i = 0; i < 8; ++i) {
    if (i + tid >= limit)
      return i;
  }
  return 100;
}
int classify(uint tid) {
  switch (tid) {
  case 0:
    return 10;
  case 1:
    if (tid == 1)
      return 11;
  default:
    break;
  }
  return 12;
}
[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  gOut[tid] = firstAtLeast(tid, 3);
  gOut[tid + 4] = classify(tid);
}
