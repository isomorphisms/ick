# Bounded ICKY compiler source lane (K2)

`__builtin_icky(…)` selects maintained ICKY syntax explicitly. Configure exactly
one absolute provider with `-ficky-parser=/path/to/protocol-executable` or
`-ficky-parser-package=/path/to/qualified-native-package`. A missing, failed,
empty, malformed or mismatching parser cannot fall through to C expression
parsing. This reserved builtin is recognized even without a provider.

The admitted results are one ASCII name or digit-only C integer token, nested
parentheses around that noun, or `name ← noun`. The parser must return exactly
one expression with complete token coverage. Other ICKY glyphs and general C
expressions, declarations, strings, aliases and suffixed/hexadecimal literals
are outside this initial lane. GCC still performs lookup, assignment checks,
conversions, target representation and code generation. Written `010` retains
GCC's integer tree (eight); ICKY's decimal Nat ten checks spelling consistency
and is never the C value.

The reader checks every `name` leaf against ICKY's
[`nameFromString`](https://github.com/dilapidated-shed/icky/blob/4165c6af32cd6f0e220eb59434129ab7cf790508/src/Name.idr).
The initial byte must be an ASCII letter or underscore. Later bytes may
also be ASCII digits. A provider that labels `β` as a name receives
`ICKY_NAME_SPELLING` even if its source frame, coordinates and C binding
agree. The same spelling can still name a variable in ordinary C.

The V3 reader recognizes the mathematical constants `ε` and `∞` as distinct
leaves. It checks the literal, UTF-8 spelling, span and token kind before
the semantic decision. In `−∞` the minus remains a separate glyph. Inside
the builtin, even a declared C identifier spelled `ε` has the constant role.
ICK defines no C type or value for either constant. A valid tree containing
one therefore gives `ICKY_CONSTANT_UNSUPPORTED` and produces no object.
Other well-formed unsupported expressions such as `x ∈ A`, `A ∋ x` and `√−1`
give `ICKY_AST_UNSUPPORTED`. The tests use an ordinary C variable named
`ε` and compare the full diagnostic for a misplaced `∞` in ordinary C
with and without a preceding builtin call.

CPP token spellings are copied before ICK's existing Unicode operator lowering.
The immutable parser buffer joins those exact spellings with single spaces.
The consumer checks the entire V3 UTF-8 frame, character/line/column/byte
coordinates, every written token, nested structure, paths and ordered coverage.
It retains actual GCC spelling and macro-expansion locations, verifies spelling
slices against physical source snapshots, then checks those snapshots again
after the child exits. Harmless source comments/spacing and simple macro
expansion are supported through these maps. CPP's explicit line-directive flag
rejects `#line` and GNU linemarkers, including redirects to existing files with
matching token text. Preprocessed inputs containing such markers, unavailable
files and pasted/spliced tokens without a unique physical slice refuse. Raw files are
bounded to 1 MiB each / 8 MiB total; parsed buffers to 64 KiB / 512 tokens / 32
group levels; protocol output to 1 MiB.

`-ficky-receipt=FILE` appends producer-observed raw snapshots, exact parsed
buffer, spelling/expansion maps, selected argv and complete protocol as TSV
with hex-encoded byte fields. `syntax-accepted` means only this compiler checked
the syntax boundary. It does not certify semantic output or independent origin.
The hosted qualifier retains external execve observations and final program
hashes separately; these are HOST_OBSERVATION, not isolated authenticated
producer admission. BC-P01-S01's approved ICK role/witness interface is still
an upstream obligation: its retained observer currently assumes clang-18.
No replacement admission system is introduced here.

The hosted workflow calls the pinned ICKY producer and independent replay
before building the exact compiler on a disposable runner. It downloads the
same-run artifact by ID and verifies its inner tar against the digest from the
replay job. The compiler consumes those exact bytes and records the parser
source revision and package digest. It invokes the package's native ELF,
Chez runtime and application directly with a fixed environment. ICKY's
separate package replay runs through Grease.

The original October run 38344914067 produced an independently replayed package
at ICKY source `bc2aad9006d3d44e896d2f5092a7ac82e7bf066b` with inner tar SHA-256
`e897b96dd7485af9eec79644e2f5db36bc12b8ff38251f39eb97a5e0778f7734`.
That evidence applies to the archived run. Each new qualification binds its
own package digest before compiling.

The test executable exercises the C++ foreign protocol boundary using output
from the real Idriç parser. Hosted positive programs assert C octal/decimal
semantics, names, groups, macros, comments and unchanged ordinary ICK syntax at
O0/O2. Compiler refusals exercise unavailable/no-op parsers, unsupported source,
neighboring glyph, fabricated maps, token paste and GCC's const assignment rule.
The refusal checks require exit 1, no object and the intended first error.
For example, case 7 must reach the read-only assignment error. Every case
from 2 through 19 must also reject the missing-provider diagnostic as
evidence. Cases that need the parser are run again with an empty provider.
The first error must then move to the protocol boundary.

The tests retain two deliberately altered streams alongside the real
parser output. Both tag a noun as a name. One mislabels ε and the other
uses β with consistent source bytes. The compiler must distinguish both
from a valid constant that lacks a C value. The real parser's refusal of β
is checked separately.

This is K2 producer qualification. Independent K3 host checks cover program
behavior, object ABI and the ignored-assignment counterexample. Registered
execution and Android acceptance of this builtin are separate.
