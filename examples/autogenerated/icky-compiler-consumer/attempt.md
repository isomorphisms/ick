# K2 compiler consumption: type and ownership sketch

Outcome: actual ICK C compilation consumes the retained Idriç ICKY parser's
version-3 tree. `__builtin_icky(target ← numeral)` is an explicitly selected
source lane; plain names/numerals and nested noun parentheses are also admitted.
Other ICKY grammar remains unsupported here. General C outside the lane keeps
its existing frontend.

The maintained Idriç producer is `dilapidated-shed/icky` at
`bc2aad9006d3d44e896d2f5092a7ac82e7bf066b`. Its actual archived native program
has been invoked with `--identity-v3`; outer/inner archive digests match the
independently qualified package. No duplicate Idriç grammar is introduced.

Domains: immutable preprocessed UTF-8 bytes; character/byte half-open intervals;
compiler-owned CPP token identities, source snapshots and spelling/expansion
locations; versioned located expression/group/name/natural/glyph nodes; GCC
typed expressions. A natural's ICKY decimal value and its C value are distinct:
written `010` binds parser decimal 10 to GCC's existing integer constant 8.

Central operations:

- capture : CPP token -> (written bytes, GCC value, spelling/expansion mapping)
- validate : immutable bytes -> CPP bindings -> V3 stream -> Either refusal tree
- lower : admitted tree -> GCC binding/type/assignment operations -> typed expression

Invariants: full source-frame equality; strict UTF-8 and all eight coordinates;
complete ordered token coverage; exact paths/group intervals/written slices;
decimal-spelling consistency; no unsupported grammar fallback. Locations must
resolve to retained real source bytes; fabricated `#line`, token-paste or other
ambiguous mappings refuse. Raw snapshots are checked again after parser exit.
CPP's existing `seen_line_directive` flag rejects logical #line/GNU markers;
matching text in another physical file cannot certify their source origin.

Effects: a bounded private input file, direct child execution of the declared
native parser ABI, exit/output checking, optional compiler-owned TSV receipt.
Acquisition and independent package acceptance remain outside the compiler.
The package's native loader/Scheme/app entrypoint is declared separately from
its Grease launch harness; the compiler calls that unchanged native entrypoint.
The older Grease harness artifact locator is unavailable and is not replaced
with stock YSH or Bash.

Foreign boundary: GCC's existing C++ frontend owns CPP tokens, line maps, trees,
lookup, conversions and assignment. The small C++ consumer validates the Idriç
protocol and feeds those existing operations. It is not a replacement parser,
an Idriç-to-C fallback, or a new managed C++ runtime. All new syntax parsing is
performed by the retained compiled Idriç program. Tests at this foreign ABI use
the same consumer code and real compiler fixtures.

Execution: source implementation is complete. The original archived parser
executed its V3 identity and produced the source fixture consumed by 22 passing
native foreign-boundary assertions. `make -f qualification/icky-consumer/Makefile
protocol` with absolute BUILD and PARSER_ROOT selects that exact package. The
test compiled with host C++11 and all warnings fatal. Address/undefined sanitizer
replay also passed with leak checking disabled: this host's ptrace environment
prevents LeakSanitizer's thread inspection; that first sanitizer invocation
failed in the runtime and is not counted as a passing check.

`protocol-test.cc` tests GCC's actual protocol reader. `protocol-mutant.cc`
replays real archived-parser output with one deliberate corruption, and can
append to its disposable raw-source fixture. Both are native foreign-boundary
tests, not substitute syntax parsers or Python/Node fallbacks. The real compiler
fixtures separately require octal eight, decimal ten, names, grouped nouns,
macro expansion, raw Unicode comments and existing ordinary ICK operations.
Outputs include objects and executables for independent consumers.

Full GCC builds use the declared disposable hosted profile; this session lacks
Flex and has less than 1 GiB free, so it is not used as a full compiler-build
host. The exact-head workflow's terminal receipts determine compiler-backed
qualification; source/local protocol results cannot stand in for that execution.
K3 independent semantic/ABI acceptance and BC-P01-S01 authenticated ICK roles
remain separate, uncompleted owner obligations. The current retained observer
at ai-ci `5c80279dfcee565f4e999d2b1f97feb966b8efd3` still fixes compile to
clang-18. No fabricated issuer, role replacement or weaker admission is supplied.

Language work: the current versioned Idriç protocol supplies the needed syntax,
positions and raw spelling. A direct typed Idriç/GCC AST foreign interface is
not implemented; this task exercises the maintained versioned process boundary.

## Restored mathematical syntax

ICKY `4165c6af32cd6f0e220eb59434129ab7cf790508` emits a V3 `constant`
leaf for ε and ∞. Bind those two exact spellings to a distinct token kind
inside the builtin. Preserve − as a separate glyph. Each constant must
match the physical spelling, UTF-8 slice, literal, path and CPP binding.
Decode the entire tree before deciding whether GCC can compile it. No
C type or value is specified for either constant, even when a C declaration
uses the name ε. Keep these leaves out of GCC lookup and code generation.
Exercise the real parser, mutated rows and compiler diagnostics separately.

## Name validation and compiler refusals

At the C++ boundary a V3 name binds an ASCII identifier to one CPP name
token. Check the first byte and each subsequent byte against the public
Idriç Name domain, independently of the provider. A synthetic name for β
must fail even if the spelling, coordinates and C declaration all agree.
An ordinary C β outside the builtin remains valid.

For each negative case check the compiler exit status, absence of an object
and the expected first diagnostic. Cross the same input with a different
provider to distinguish parser use from early success or early refusal.
Preserve the real provider output as the control for each changed record.
