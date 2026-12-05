# SIMT-Step Dialect Reference

## Attributes

- `simt_step.scope`: enum (`Thread`, `Subgroup`, `Workgroup`)
- `simt_step.memsem`: enum (`None`, `Acquire`, `Release`, `AcqRel`)
- `simt_step.memspace`: enum (`Generic`, `Global`, `Shared`, `Private`)
- `simt_step.wmma_role`: enum (`MatrixA`, `MatrixB`, `Accumulator`)
- `simt_step.wmma_layout`: enum (`None`, `RowMajor`, `ColMajor`)

## Types

- `!simt_step.mask<width?>` – bitmask type representing active lanes.
- `!simt_step.resource<space, elem>` – typed buffer/resource handle in a concrete memory space.
- `!simt_step.wmma_fragment<role, m x n x k, elem, layout>` – WMMA fragment type.
  The current verifier intentionally accepts only the exact pedagogical CUDA slice used by the interpreter:
  `m16n16k16`, `matrix_a` as `f16 col_major`, `matrix_b` as `f16 row_major`,
  and `accumulator` as `f32` with layout `None`.

## Operations

The interpreter runs only part of this list; `Design.md` ("Not implemented")
names the ops it runs. Among others, it does not run the `group_*` ids,
`mem_load`/`mem_store`, the `buffer.atomic_*` ops, or the `mask_*` ops.

### Wave collectives
- `simt_step.wave_all` – returns an `i1` indicating whether all active lanes satisfy the predicate. Declared only: the interpreter does not run it.
- `simt_step.wave_any` – returns an `i1` indicating whether any active lane satisfies the predicate. Declared only: the interpreter does not run it.
- `simt_step.wave_ballot` – produces an integer mask (`i64`) identifying lanes with `true` predicate values. Declared only: the interpreter does not run it.
- `simt_step.wave_count_bits` – returns an `i32` count of lanes whose predicate evaluates to `true`.
- `simt_step.wave_mma` – fixed pedagogical subgroup MMA op. The current form takes three `f32` scalars per lane `(lhs, rhs, acc)` and executes a collective 2x2 matrix multiply-accumulate across exactly four participating lanes, returning one `f32` result per lane. This is the bootstrap form for interpreter semantics, not the final fragment-typed design.

### WMMA fragment ops
- `simt_step.wmma_fill` – collectively fills an accumulator fragment from a uniform `f32` value.
- `simt_step.wmma_poison` – produces a WMMA fragment with poison/unknown contents, primarily for tests that need target-level uninitialized fragment declarations.
- `simt_step.wmma_load_matrix` – collectively loads a fragment from a typed resource with explicit `base` and `stride` operands.
- `simt_step.wmma_mma` – collectively computes `A * B + C` over three fragment operands and returns an accumulator fragment.
- `simt_step.wmma_store_matrix` – collectively stores an accumulator fragment to a typed resource with explicit `base`, `stride`, and layout.

Current interpreter restrictions for the WMMA ops:
- subgroup width must be exactly `32`
- all lanes in the warp must participate in the collective
- `wmma_store_matrix` cannot materialize a `wmma_poison` fragment to concrete interpreter memory
- `wmma_load_matrix` and `wmma_store_matrix` currently require uniform resource/base/stride across the warp
- `wmma_mma` currently requires identical fragment operands across the warp

### Synchronization & state
- `simt_step.barrier` – synchronization barrier with optional `scope` / `memsem` enums. The interpreter treats it (and `simt_step.fence`) as a no-op.
- `simt_step.dispatch_thread_id` – yields the dispatch-space thread id; the result
  type matches the builtin usage (scalar or vector).
- `simt_step.group_thread_id` – yields the workgroup-local thread id in the form
  requested by the builtin (scalar or vector).
- `simt_step.group_id` – returns the workgroup identifier within the dispatch
  grid (typically a three-component vector).
- `simt_step.group_index` – returns the flattened workgroup index (scalar).
- `simt_step.lane_id` – yields the current lane identifier as `index`.

### Memory (placeholders)
- `simt_step.mem_load` – load from the supplied address operand, yielding a value of arbitrary type.
- `simt_step.mem_store` – store the given value to the supplied address.
- `simt_step.buffer.load` / `simt_step.buffer.store` – typed buffer resource access with explicit element indices.
- `simt_step.buffer.atomic_add` – atomic add returning the previous element value.
- `simt_step.buffer.atomic_exchange` – atomic exchange returning the previous element value.
- `simt_step.buffer.atomic_compare_exchange` – compare-and-exchange on a buffer element, returning the previous value.
- `simt_step.buffer.atomic_min` / `.max` – atomic min/max updates returning the previous element value.
- `simt_step.buffer.atomic_and` / `.or` / `.xor` – atomic bitwise operations returning the previous element value.

### Extension hook
- `simt_step.custom` – plugin-defined instruction. Requires an `instr` string attribute and optional `params` dictionary; operands/results are variadic and unconstrained. The interpreter does not run it.

### Structured control flow
- `simt_step.switch` – structured multi-way branch. Operands are the selector followed by the initial values for each carried result; the results are the carried values. The region has one block per case plus the default block, and `default_index` names the default block. `case_values` lists the selector value of each non-default block, in block order, so it has one entry fewer than the region has blocks. Each block ends with `simt_step.yield`; `yield {fallthrough = true}` continues into the next block. Execution semantics are in `Design.md`.

---

This reference is a living document; update it when new ops/attributes/types land.
