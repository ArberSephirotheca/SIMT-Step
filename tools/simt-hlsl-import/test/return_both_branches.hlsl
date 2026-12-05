// RUN: %simt-hlsl-import %s | %mlir-file-check --check-prefix=MLIR %S/return_both_branches.mlir

[numthreads(4, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  if (tid == 0)
    return;
  else
    return;
}
