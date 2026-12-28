#!/bin/sh
# winmm_exports.sh <names> <folder>: writes winmm.def and winmm_exports.S, one jump for each name.
{
    echo "LIBRARY winmm"
    echo "EXPORTS"
    sed 's/.*/    & = Proxy_&/' "$1"
} > "$2/winmm.def"
{
    echo '    .data'
    echo '    .globl winmm_pointers, winmm_names'
    echo '    .balign 8'
    echo 'winmm_pointers:'
    sed 's/.*/p_&: .quad winmm_missing/' "$1"
    echo 'winmm_names:'
    sed 's/.*/    .quad n_&/' "$1"
    echo '    .quad 0'
    sed 's/.*/n_&: .asciz "&"/' "$1"
    echo '    .text'
    echo 'winmm_missing:'
    echo '    xorl %eax, %eax'
    echo '    ret'
    grep -v '^timeBeginPeriod$' "$1" | sed 's/.*/    .globl Proxy_&\nProxy_&: jmp *p_&(%rip)/'
} > "$2/winmm_exports.S"
