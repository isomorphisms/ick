# IDK host-only check. Invoke from the repository root with the job's rebuilt
# DMD_BIN, RUNTIME_IMPORT and the PR's exact BASE_SHA and HEAD_SHA.
SELF := $(lastword $(MAKEFILE_LIST))
OUT ?= .representation-build/e5m3-left
CASE := dmd/qualification/e5m3-left/acceptance.d
SCALAR := dmd/library/icky/imprecise.d
LAYOUT := dmd/library/icky/experimental/e5m3_left.d
DIR = $(OUT)/$(VIEW)
FLAGS = -betterC -fPIC -I"$(RUNTIME_IMPORT)" -I"$(DIR)/dmd/library"
COMPILE = "$(DMD_BIN)" $(FLAGS) $(2) "$(DIR)/$(SCALAR)" "$(3)" "$(DIR)/$(CASE)" -of="$(DIR)/$(1)"
export LC_ALL := C

.PHONY: check snapshot
check:
	test -x "$(DMD_BIN)" && test -f "$(RUNTIME_IMPORT)/object.d"
	test "$$(git rev-parse HEAD)" = "$(HEAD_SHA)"
	test "$$(git rev-parse --verify "$(BASE_SHA)^{commit}")" = "$(BASE_SHA)"
	mkdir -p "$(dir $(OUT))"
	mkdir "$(OUT)"
	printf 'base\t%s\nhead\t%s\n' "$(BASE_SHA)" "$(HEAD_SHA)" > "$(OUT)/source.tsv"
	git rev-parse HEAD^{tree} > "$(OUT)/head.tree"
	git merge-tree --write-tree "$(BASE_SHA)" "$(HEAD_SHA)" > "$(OUT)/integrated.tree"
	# Reusing this compiler requires identical compiler inputs.
	git diff --exit-code HEAD "$$(cat "$(OUT)/integrated.tree")" -- dmd/compiler
	sha256sum "$(DMD_BIN)" "$(RUNTIME_IMPORT)/object.d" "$(SELF)" > "$(OUT)/producer.sha256"
	cat "$(OUT)/source.tsv" "$(OUT)/head.tree" "$(OUT)/integrated.tree" "$(OUT)/producer.sha256"
	$(MAKE) -f "$(SELF)" snapshot VIEW=head
	$(MAKE) -f "$(SELF)" snapshot VIEW=integrated

# GNU Make prints each invocation. Preserve its exact arguments with each result.
define exercise
	printf '%s\n' '$(call COMPILE,$(1),$(2),$(DIR)/$(LAYOUT))' > "$(DIR)/$(1).command"
	$(call COMPILE,$(1),$(2),$(DIR)/$(LAYOUT))
	"$(DIR)/$(1)" > "$(DIR)/$(1).log" 2>&1; printf '%s\n' "$$?" > "$(DIR)/$(1).status"
	grep -Fx 0 "$(DIR)/$(1).status"
	grep -Fx 'PASS: all 65536 FP16 inputs and all 65536 storage validation inputs' "$(DIR)/$(1).log"
	grep -Fx 'PASS: all 512 values; all 262144 pairs for add/sub/explicit-half-multiply and six comparisons' "$(DIR)/$(1).log"
	grep -Fx 'PASS: 1488 binary32 rounding-boundary neighbours and ties; NaN normalization stays specified' "$(DIR)/$(1).log"
	printf '%s\n' '$(call COMPILE,$(1)-bad,$(2),$(DIR)/e5m3_left.d)' > "$(DIR)/$(1)-bad.command"
	$(call COMPILE,$(1)-bad,$(2),$(DIR)/e5m3_left.d)
	"$(DIR)/$(1)-bad" > "$(DIR)/$(1)-bad.log" 2>&1; printf '%s\n' "$$?" > "$(DIR)/$(1)-bad.status"
	grep -Fx 134 "$(DIR)/$(1)-bad.status"
	grep -E 'acceptance[.]d:[0-9]+: .*actual.*==.*expected' "$(DIR)/$(1)-bad.log"
	sha256sum "$(DIR)/$(1)" "$(DIR)/$(1)-bad" "$(DIR)/$(1).log" "$(DIR)/$(1)-bad.log" >> "$(DIR)/outputs.sha256"
endef

snapshot:
	mkdir "$(DIR)"
	git archive -o "$(DIR)/sources.tar" "$$(cat "$(OUT)/$(VIEW).tree")" $(SCALAR) $(LAYOUT) $(CASE)
	tar -xf "$(DIR)/sources.tar" -C "$(DIR)"
	sed 's/ || (remainder == 64u \&\& (rounded \& 0x0080u))//' "$(DIR)/$(LAYOUT)" > "$(DIR)/e5m3_left.d"
	! cmp -s "$(DIR)/$(LAYOUT)" "$(DIR)/e5m3_left.d"
	sha256sum "$(DIR)/$(SCALAR)" "$(DIR)/$(LAYOUT)" "$(DIR)/$(CASE)" "$(DIR)/e5m3_left.d" > "$(DIR)/sources.sha256"
	$(call exercise,debug,)
	$(call exercise,optimized,-O -inline)
	cmp "$(DIR)/debug.log" "$(DIR)/optimized.log"
	cat "$(DIR)/sources.sha256" "$(DIR)/outputs.sha256"
