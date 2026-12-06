// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/switch_if_break.mlir

RWBuffer<int> gOut : register(u0);

[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  int r = 0;
  switch (tid) {
  case 0:
  case 2:
    r = 1;
    if (tid == 2)
      break;
    r = 2;
  case 1:
    r = r + 10;
    break;
  default:
    r = 7;
    break;
  }
  gOut[tid] = r;
}
