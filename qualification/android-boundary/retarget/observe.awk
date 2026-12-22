# LC_ALL=C readelf -WhsAr -x .layout -x .samples -x .slot -x .text.load
# Return the first violated invariant. Infrastructure failures are never passes.
BEGIN {
    if (abi == "armeabi-v7a") {
        width = 4
        machine = "ARM"
        marker = "$t"
        shape = "0404080c0c04"
        relocation = "R_ARM_ABS32"
        slot = "04000000"
        # ldr r0, [r0, #4] ; bx lr
        code = "40687047"
    } else if (abi == "arm64-v8a") {
        width = 8
        machine = "AArch64"
        marker = "$x"
        shape = "080810180c04"
        relocation = "R_AARCH64_ABS64"
        slot = "0000000000000000"
        # ldr s0, [x0, #4] ; ret
        code = "000440bdc0035fd6"
    } else exit 2
}
$1 == "Class:" { class = $2 }
$1 == "Machine:" { arch = $2 }
$1 == "Data:" && /little endian/ { little = 1 }
$1 == "Type:" { kind = $2 }
/Tag_ABI_VFP_args: VFP registers/ { hard = 1 }
/Tag_CPU_arch: v7$/ { v7 = 1 }
/Tag_THUMB_ISA_use: Thumb-2/ { thumb2 = 1 }
$4 == "SECTION" { names[$7] = $8 }
$4 == "FUNC" && $8 == "load_second" {
    entry = $2
    text_section = $7
    size = $3
}
$4 == "NOTYPE" && $8 ~ /^\$[atx]([.]|$)/ && $2 == 0 {
    mapping[$7] = substr($8, 1, 2)
}
$4 == "OBJECT" && $5 == "GLOBAL" && $7 != "UND" && $2 == 0 {
    bytes[$8] = $3
    owner[$8] = names[$7]
}
$1 == "Relocation" { in_slot = ($3 == "'.rel.slot'" || $3 == "'.rela.slot'") }
in_slot && $3 ~ /^R_/ {
    count++
    target = $5
    rel = $3
    location = $1
    explicit_addend = ($6 == "+" && $7 == "4" && NF == 7)
    implicit_addend = (NF == 5)
}
$1 == "Hex" {
    split($0, fields, "'")
    section = fields[2]
}
$1 ~ /^0x/ {
    # One line per section, with at most three words before the ASCII column.
    data[section] = data[section] $2
    if (section == ".layout" || (width == 8 && section != ".samples"))
        data[section] = data[section] $3
    if (section == ".samples") data[section] = data[section] $3 $4
}
END {
    if (!width || !class || !arch || !kind || !text_section) exit 2
    if (class != "ELF" width * 8 || arch != machine || !little || kind != "REL")
        print "identity"
    else if (names[text_section] != ".text.load" || mapping[text_section] != marker || entry != (width == 4) ||
             (width == 4 && (!thumb2 || !v7 || hard)))
        print "isa"
    else if (owner["selected"] != ".slot" || owner["layout"] != ".layout" ||
             bytes["selected"] != width || bytes["layout"] != 6 || data[".layout"] != shape)
        print "layout"
    else if (owner["samples"] != ".samples" || bytes["samples"] != 12 || data[".samples"] != "0000803f0000004000008040")
        print "payload"
    else if (count != 1 || location != 0 || rel != relocation || target != "samples" ||
             ("x" data[".slot"]) != ("x" slot) || !(width == 4 ? implicit_addend : explicit_addend))
        print "relocation"
    else if (size != length(code) / 2 || ("x" data[".text.load"]) != ("x" code))
        print "load"
    else print "pass"
}
