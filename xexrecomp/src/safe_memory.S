# Reads and writes of game memory that may hit an address the game never committed.
# A fault inside one of them lands on safe_fail (see OnFault in host.cpp), which returns 0.
    .text
    .globl safe_begin, safe_end, safe_fail
    .globl safe_read8, safe_read16, safe_read32, safe_write8, safe_write16, safe_write32
safe_begin:
safe_read8:
    movzbl (%rcx), %eax
    ret
safe_read16:
    movzwl (%rcx), %eax
    rolw $8, %ax
    ret
safe_read32:
    movl (%rcx), %eax
    bswapl %eax
    ret
safe_write8:
    movb %dl, (%rcx)
    ret
safe_write16:
    rolw $8, %dx
    movw %dx, (%rcx)
    ret
safe_write32:
    bswapl %edx
    movl %edx, (%rcx)
    ret
safe_end:
safe_fail:
    xorl %eax, %eax
    ret
