# Sun F03: FP16-positioned signed E5M3 experiment

Recommendation: **retain as an alternate execution representation; do not
adopt as the default**. Host semantics pass, but ARM/Thumb generated code and
timing are still blocked. This is an incomplete ARM experiment, not an ARM
performance result.

## Representation and semantics

`icky.experimental.e5m3_left.LeftE5M3` holds `(logical_code & 0x01ff) << 7`
in a private `ushort`. Its size is two bytes, identical to `E5M3`.
Its sign is bit 15, exponent is bits 14–10, fraction is bits 9–7;
bits 6–0 are always zero. Raw storage admission rejects malformed low bits
and preserves the destination. Arrays remain two bytes per element; this
experiment adds neither dense nine-bit packing nor SIMD primitives.

The authoritative numerical contract stays in [signed-e5m3.md](signed-e5m3.md).
Direct addition/subtraction convert to the existing right-aligned E5M3 type,
use its exact-dyadic arithmetic, then restore the alternate layout. They do
not use FP16 arithmetic. This intentionally conservative lane exposes the
cost of crossing into the existing arithmetic implementation; it does not
measure a newly optimized left-layout integer adder.

Widening returns `Float16.from_code(payload)`, preserving bits without a shift.
Narrowing rounds the discarded seven FP16 fraction bits to nearest, ties to
even, including subnormal/normal carry and finite/infinity overflow. FP16
NaNs become the contract's positive canonical E5M3 NaN, `0xfc << 7`.
Raw widening retains NaN payloads; numeric conversion may canonicalize them.

Numeric `-value` and `value.negate()` flip the sign of finite values,
signed zeros and infinities. For every NaN they return `0x0fc`, the
canonical positive quiet NaN. In either sign, fraction 1–3 encodes a signaling
NaN and 4–7 a quiet NaN. All 14 encodings follow the same arithmetic rule.
The storage operation `value.toggle_sign_bit()` preserves the fraction and
exponent. It sends `0x0fc` to `0x1fc`. Only `0x1fc` among the 14 NaNs maps
to `0x0fc` under both operations. Two toggles restore the exact storage word.

Direct E5M3 multiplication and division remain rejected. The explicit experiment helper
widen → established Float16 multiply → E5M3 narrow retains the existing
promotion boundary, including both rounding steps. It is not a newly defined
E5M3 multiplication operator. Comparisons are experimental numeric predicates,
with unordered NaNs and equal signed zeros, checked against decoded values.

## Exhaustive host qualification

The layout suite runs under the owned IDK compiler in debug and
`-O -inline` BetterC builds. Its coverage includes

- all 512 logical encodings including exact decode, FP16 payload, raw sign
  reversal, its inverse and numeric negation in both layouts;
- all 65,536 storage words: accept exactly the 512 canonical words, preserve
  the output on rejection;
- all 65,536 FP16 encodings: alternate and matched right-layout narrowing
  agree with the established E5M3 conversion, including NaN normalization;
- all 262,144 ordered pairs: add, subtract, explicit promoted multiplication,
  and six numeric comparisons; every result has zero low seven bits;
- 1,488 binary32 inputs: predecessor, midpoint and successor for every
  positive finite rounding boundary, including underflow and overflow, for
  both signs. Expected tie outcomes are derived from code parity.

The layout suite shares the integer adder between the two representations.
The separate [grid emitter](../dmd/qualification/representations/emitted.d)
uses the right layout by default and the left layout with
`-version=LeftE5M3Layout`. Both emit logical codes for 512 negations and
all ordered pairs of sums, differences, equalities and less-than comparisons.
The two tables must match byte for byte. An
[integer oracle](../dmd/qualification/representations/grid.pi) checks those
results independently and must reject an inverted infinity comparison.
The [instruction check](../dmd/qualification/representations/implementation.pi)
follows the calls in the same x86-64 executables. Both layouts must reach
the integer sum and quantizer. Each left-layout sum must also show its
conversion to logical codes, either through the reference helper or through
two inlined seven-bit shifts. This guards against testing the default
layout twice. The separate Float16 control still has to produce the same
table and fail the instruction check for both arithmetic operations.

The layout suite also recompiles two deliberately faulty implementations.
One loses odd ties during narrowing and the other uses raw sign reversal
for numeric negation. Each must fail its own assertion.

The [original host receipt](../dmd/qualification/e5m3-left/results/receipt.md)
predates the numeric negation checks. It measured raw sign reversal.

## ARM/Thumb boundary comparison

`dmd/qualification/e5m3-left/layout-thumb.S` preserves handwritten Thumb-2
probes. They are **unassembled and unexecuted**, and are not compiler-generated
Idriç/IDK evidence. The instruction counts below exclude the return:

| Boundary | Right-aligned | Left-aligned |
|---|---|---|
| Load FP16-positioned payload | `ldrh; lsls #7` (2) | `ldrh` (1) |
| Load code for unchanged integer adder | `ldrh` (1) | `ldrh; lsrs #7` (2) |
| Store canonical result code | `strh` (1) | `lsls #7; strh` (2) |
| Narrow arbitrary FP16 | shared RNE bit quantizer, then `lsrs #7` | shared RNE bit quantizer |

For two inputs and one output, using the unchanged integer adder adds two
right shifts and one left shift to the alternate lane. In an explicitly
FP16-promoted multiply/store path, the alternate lane can instead remove two
input shifts and the final code-repositioning shift. Rounding, NaN handling,
and storage validation remain obligations in either representation. The
handwritten narrowing wrapper uses a call and stack save for convenience;
that wrapper overhead is not an intrinsic layout cost. The shared quantizer
uses scratch r2/r3; actual register pressure and code size need target emission.

The owned IDK compiler rejects `-mtriple=armv7a-linux-androideabi21` with exit
1 and an unrecognized-switch diagnostic. No qualified ARM/Thumb generator
for this signed IDK scalar was available in the selected lane. The historical
`fuego-ironworks/idric-arm-thumb` repository's current `main` owns DEX and
explicitly excludes ARM implementation paths. Moving this experiment onto DEX
or importing unrelated compiler backend work would violate its scope.

The inspected ARM development branch `fix/compact-promotion-boundary`, head
`185f3ecb0d5fbd5e4a363b77ec4512e09d0dcf56`, still defines `OotomoE5M3` as
unsigned storage conversion and rejects arithmetic in
`src/Backend/ARMThumb/Emit.idr`. Its scalar helper uses the unsigned codec.
Substituting it for the signed nine-bit type would change semantics. The
required target gap is signed E5M3 admission and lowering, not merely finding
an ARM assembler.

## Benchmark method and interpretation

`dmd/qualification/e5m3-left/benchmark.d` measures six separately instantiated
kernels: 0 sequential raw loads, 1 load/widen, 2 load/add, 3 32 immediate-rounded
additions per element, 4 load/explicit-FP16-multiply/narrow/store, and 5
widen/narrow/store. Arrays have 256, 16,384 and 1,048,576 elements, seven timed
samples per layout/kernel/size. A further streaming tier uses 33,554,432
elements and three samples: 64 MiB input exceeds the observed 32 MiB host L3;
store kernels have a 128 MiB working set. The repeated-add kernel uses the
smaller tiers to avoid conflating arithmetic cost with this streaming test.

Allocation and initialization precede timing; each sample warms its kernel,
uses a monotonic clock, and verifies checksums. Order alternates by sample.
Stored outputs are consumed after timing; cross-layout logical checksums must
also match. Inputs are deterministic positive finite codes 1–240. Exceptional
values and signs are exhaustively qualified, but not performance workloads.
Modulo indexing and shared arithmetic calls can dominate some kernels.
Measurements are a single shared-container campaign, not confidence intervals.

Both layouts use the same bit-rounding algorithm when narrowing FP16. The
right-layout control is tested against the existing `E5M3.from_float` codec;
using its slower general binary32 conversion only on the right would confound
quantizer optimization with layout choice. Production `E5M3` remains unchanged.

Host: Ubuntu 24.04.3, x86-64, AMD EPYC 9V74; compilation uses the rebuilt IDK
DMD 2.113.0. LDC 1.36.0 bootstraps that compiler only; it is not the consumer
compiler. Host measurements cannot establish performance on MIRO A1, C67,
Thumb or ARM. Raw results, medians and generated x86 kernel bodies are in
`dmd/qualification/e5m3-left/results/`.

Streaming tier (three samples per layout):

| Streaming kernel | Right median | Left median | Left/right |
|---|---:|---:|---:|
| Sequential load | 20.49 ms | 20.36 ms | 0.994 |
| Load/widen | 20.63 ms | 20.36 ms | 0.987 |
| Load/add | 707.36 ms | 723.34 ms | 1.023 |
| Multiply/store | 488.45 ms | 444.88 ms | 0.911 |
| Conversion/store | 124.85 ms | 94.63 ms | 0.758 |

The table is host diagnostic evidence only. In this campaign the streaming
add path costs about 2.3% more, multiply/store costs about 8.9% less, and
conversion/store costs about 24.2% less. At 1,048,576 elements the repeated-add
kernel is approximately tied (left/right 1.004). Tiny differences in a shared
container should not be treated as established microarchitectural effects.

Static x86 instruction counts include prologues and loops but exclude callees;
they are not dynamic instruction counts. Shared arithmetic, FP16 codec, and
quantizer bodies must be included when assessing total execution cost.
No packed SIMD instructions appear in the inspected kernel bodies.

The generated x86 widening loop for the alternate layout uses a stack store
and reload; the right-layout loop uses a shift and mask without that spill.
Eliminating a shift in source therefore does not ensure cheaper execution.

## Conversions and dot products with independent checks

The earlier mode 5 starts with a valid E5M3 code and widens it, so clearing
the low seven bits passes every workload checksum. Its timing only measures
the aligned round trip. The two additional modes preserve all earlier modes
and alternate the layouts over seven samples.

- Mode 6 starts with ordinary binary16 inputs. For all 248 positive lower
  codes and both signs it uses the half payload immediately below, at and
  immediately above each midpoint. All 1,488 cases repeat 256 times. After
  timing, a direct parity rule checks each stored code, including the overflow
  tie. A deliberate truncation in place of narrowing failed on a single code.
- Mode 7 uses pairs of observed signed E5M3 operands. Each 32-term dot
  multiplies widened binary16 values, sums in binary32, rounds the completed
  sum to binary16 and narrows it to an E5M3 output. The operand range gives
  exact products in binary16. An independent calculation reads both arrays,
  converts their codes to integer sixteenths, sums integer products and
  uses the established reference converter after half rounding. Dropping
  term 32 from the timed loop failed the per-output check.

The [rerun table](../dmd/qualification/e5m3-left/results/host-boundary-rerun.tsv)
contains all 310 measurements. All 155 paired checksums matched. One local
Linux x86-64 container on a Xeon Platinum 8573C gave these medians.

| Workload | Right | Left |
| --- | ---: | ---: |
| 380,928 off-grid half conversions | 2.483 ms | 1.611 ms |
| 16,384 full dots of 32 terms | 9.937 ms | 7.790 ms |

Timings in this shared environment vary substantially. The two controls
establish observable work and rounding behavior. They provide no basis
for changing the target layout.

The IDK DMD 2.113.0 host bundle identifies compiler source
`45a65d8b8c8928843b1bdaa1e737ce8b5ae814e0`. Its file manifest verified.
I compiled the unchanged exhaustive test with BetterC and the timed source
with BetterC, imported icky modules, optimization and inlining. The latter
used `-I=dmd/library -betterC -i=icky -O -inline`. The direct target
selector rejected armv7a and thumbv7a as unknown architectures. The earlier
unrecognized `-mtriple` option alone would not establish this.

| SHA-256 identity | Digest |
| --- | --- |
| IDK compiler executable | `6f7c533e5cd1a3552a7bdc82d9eaaf35e64c546553725366a845291cd8a2c0a5` |
| Benchmark source | `09af2e39f5a4e50151fd0255ac58cede32bfecb6066bb8b2c997386ccd1b83e1` |
| Benchmark executable | `d08003ba035a76ed7e3efa0d9a100ebaf2995d9c30c8e0f87803311127d8c95a` |

## Remaining acceptance

| Deliverable | State |
|---|---|
| Alternate type and existing layout preserved | COMPLETE |
| Exhaustive cross-layout host tests | COMPLETE |
| Generated x86 body/size comparison | COMPLETE |
| Host timing and large-array streaming benchmark | COMPLETE |
| Handwritten Thumb boundary comparison | COMPLETE, static source only |
| ARM/Thumb generated code, actual code size and register costs | BLOCKED: no qualified target generator in selected IDK lane |
| ARM/Thumb runtime and physical-phone timing | NOT_RUN |
| Default representation adoption | REJECTED for now: evidence incomplete |

Retain the experiment until a qualified target can run both layouts with the
same arithmetic policy. Adopt only if important target paths improve without a
compensating regression. Host conversion wins alone do not meet that condition.
