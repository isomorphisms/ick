# ICK

Isomorphismes' C Kompiler.

ICK is the general/C compiler line. IRK is the separate R experiment.

## Compiler foundation

ICK is GCC-derived. This repository now owns the ICK source layer: `gcc/` is
an immutable ordinary-GCC reference, while [`ick/source/`](ick/source/) holds
the complete compiler files changed by ICK. [`ick/materialize.sh`](ick/materialize.sh)
combines those checked inputs into a build tree without changing the reference.

The import is deliberately squashed. [`ick/SOURCE.lock`](ick/SOURCE.lock)
records both the GCC base and the formerly live `isomorphisms/rhs` ICK source
commit without pulling either repository's enormous history into this one.

See:

- [`LICENSING.md`](LICENSING.md) for the GCC/runtime/model licensing boundaries.
- [`docs/targets.md`](docs/targets.md) for the orthogonal target model.
- [`docs/c-assignment-arrow.md`](docs/c-assignment-arrow.md) for Icky C `←` assignment.
- [`docs/c-multiplication-glyph.md`](docs/c-multiplication-glyph.md) for Icky C `×` multiplication.
- [`docs/native-polar-float128.md`](docs/native-polar-float128.md) for native binary128 math and complex storage qualification.
- [`docs/c-division-glyph.md`](docs/c-division-glyph.md) for Icky C `÷` division.
- [`docs/android-release-gate.md`](docs/android-release-gate.md) for the Android/F-Droid compiler qualification matrix.
- [ARM retarget regression](qualification/android-boundary/retarget/README.md) for a Float32 load, pointer layout and relocation checks.
- [`docs/bootstrap-generators.md`](docs/bootstrap-generators.md) for Bison/Yacc, retained gengtype Flex generation and ICKY's unimplemented integration boundary.
- [`docs/imprecise-types.md`](docs/imprecise-types.md) for the five low-precision numeric types.
- [`docs/circle96.md`](docs/circle96.md) for finite Circle96 machine geometry.
- [`docs/d-gpu-prior-art.md`](docs/d-gpu-prior-art.md) for D-to-GPU compiler prior art and open design questions.

The current four-ABI workflow proves the focused compiler/object/link boundary
for every public Android NDK ABI. It does not yet prove Android runtime
execution, the complete Wegert library, APK packaging, or F-Droid rebuilding.
Release qualification remains explicit and per target.

Qualification workflows check out the exact PR head and pin external actions
by commit. The shared ai-ci contract under `.github/ai-ci/` rejects mutable
action references and a return to synthetic merge checkouts. These source
checks do not replace compiler, Android runtime, or device acceptance.

To materialize the compiler source:

```sh
git submodule update --init gcc
sh ick/materialize.sh gcc build/ick-source
```

See [`ick/README.md`](ick/README.md) for the source-ownership rule.

## Imprecise storage types

The signed OCP FP8 formats exposed by `<ick/imprecise.h>` are `E4M3`
(1/4/3) and `E5M2` (1/5/2). Together with `Float16` and `E3M2`, they
have explicit binary32 one-operation-then-requantize arithmetic. The
unrelated unsigned Ootomo–Naruse storage codec is named `OotomoE5M3` and
has no scalar arithmetic. Neither that codec nor NVIDIA/PTX's `UE5M3`
block scale is an alias for signed OCP FP8.

`<ick/circle.h>` exposes `Circle96`, `Rotation96`, `Reflection96`, and
`Tangent96` as distinct geometric categories with exact 96-position rotation,
reflection, sector, and local-displacement operations.

## Meaning model

The first shared component in this repository is a small meaning model for turning words in a binding name into proposed compiler claims. For example, `image` or a close word such as `picture` can propose the semantic kind `Image`. A target compiler must then check that claim with actual type evidence; vector similarity is not the check.

The model is deliberately the same pinned artifact used by IRK so that a word does not change meaning merely because the output language changed.

```sh
sh model/fetch.sh
```

The working R prototype lives at https://github.com/dilapidated-shed/irk.
