// The while loop's counter k is declared in the for body, so only acc and i
// are carried by the for loop.
// MLIR-LABEL: module {
// MLIR:     %{{.*}}:2 = "simt_step.loop"(
// MLIR:       %{{.*}}:2 = "simt_step.loop"(
// MLIR:       }) : (i32, i32) -> (i32, i32)
// MLIR:     }) : (i32, i32) -> (i32, i32)
