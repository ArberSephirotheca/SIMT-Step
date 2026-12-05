# Documents

Status as of 2026-12-04. `Design.md` in the repo root states the execution
model the code implements; `AGENTS.md` holds the contributor rules. When you
add a document, list it here. When code makes a document wrong, fix it or move
it to "Historical notes".

## Reference

These describe the current code.

| Document | Topic |
| --- | --- |
| [BUILD.md](BUILD.md) | Build, tools, and tests |
| [fuzzing.md](fuzzing.md) | Program generator, standard suites, and GPU harnesses |
| [SimtStepDialect.md](SimtStepDialect.md) | `simt_step` op reference |

## Guides

| Document | Topic |
| --- | --- |
| [CONTRIBUTING_CUDA_FRONTEND.md](CONTRIBUTING_CUDA_FRONTEND.md) | Extending the CUDA importer |
| [LOWERING_ALGEBRA_DESIGN.md](LOWERING_ALGEBRA_DESIGN.md) | The lowering algebra the frontends use (`Frontends/Common/LoweringAlgebra.h`) |
| [HLSL_TOOLCHAIN.md](HLSL_TOOLCHAIN.md) | Building Clang with HLSL targets |
| [simt_step_to_hlsl.md](simt_step_to_hlsl.md) | Design notes for the HLSL raiser |

## Plans

Work that is not done, or only partly done.

| Document | Topic |
| --- | --- |
| [MMA_IMPLEMENTATION_CHECKLIST.md](MMA_IMPLEMENTATION_CHECKLIST.md) | Subgroup MMA support; the WMMA ops landed in part in 2026-04 |
| [TODO_LONGTERM.md](TODO_LONGTERM.md) | Roadmap from 2025-10 |
| [todo_tests.md](todo_tests.md) | Test ideas for interpreter masks |
| [HLSL_RESOURCE_MODEL.md](HLSL_RESOURCE_MODEL.md) | HLSL resource model |
| [dynamic_block_design.md](dynamic_block_design.md) | Dynamic block scheduler; dynamic blocks now exist, see `Design.md` |

## Historical notes

These describe code that changed or no longer exists. Do not use them as a
reference.

| Document | Why it is historical |
| --- | --- |
| [mask_flow.md](mask_flow.md) | An earlier CPS prototype; its defaults, fields, and mask rules differ from the code |
| [DIALECT_DESIGN.md](DIALECT_DESIGN.md) | 2025-10 sketch; workgroups, the mask stack, `scf` ops, and the structured lowering do not exist |
| [gpu_interpreter_design.md](gpu_interpreter_design.md) | 2025-10 discussion notes |
| [SimtStructuredDialect.md](SimtStructuredDialect.md) | The `simt_struct` dialect, removed on 2025-12-17 |
| [structured_cfg_builder_plan.md](structured_cfg_builder_plan.md) | The `SimtStepToStructured` pass, removed on 2025-12-17 |
| [structured_cfg_mask_model.md](structured_cfg_mask_model.md) | The mask model of the removed structured lowering |
| [HLSL_IMPORT_GAP.md](HLSL_IMPORT_GAP.md) | Compares with the legacy MiniHLSL interpreter, which is not in this repo |
