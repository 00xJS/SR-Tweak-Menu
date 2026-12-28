#!/usr/bin/env python3
"""make_code.py <hooks.txt> <menu folder> <before|after> <out.cpp>

Writes a stand-in for the game code SaintsRow-XEXRecomp compiles on a player's PC: a function at every address the
menu hooks or calls, which does next to nothing, and the same exported tables. No game file is needed or used.
"before" is a game code compiled without the menu's hooks, "after" one compiled with them.
"""
import pathlib
import re
import sys

SPECIAL = {
    0x82209E30: """
    uint32_t sp = uint32_t(ctx.r[1]) - 0x100;
    ctx.r[1] = sp;
    ctx.r[3] = 0; ctx.r[4] = 1; ctx.r[5] = sp + 0x50; ctx.lr = 0x82209E40;
    ctx.imports[1](ctx, base);
    // what the game got from the controller, for the test program
    for (int i = 0; i < 16; i++) base[0x50000000u + i] = base[sp + 0x50 + i];
    ctx.r[3] = 0; ctx.lr = 0x82209E50;
    sub_82200700(ctx, base);
    ctx.r[1] = sp + 0x100;""",
    0x8264EAA8: """
    // UTF-16 text at r5: append it to the test program's list
    uint32_t n = __builtin_bswap32(*(uint32_t*)(base + 0x50000100u)), at = uint32_t(ctx.r[5]);
    if (n < 0xF000) {
        for (int i = 0; i < 200 && (base[at + 2 * i] || base[at + 2 * i + 1]); i++) base[0x50000200u + n++] = base[at + 2 * i + 1];
        base[0x50000200u + n++] = '\\n';
        *(uint32_t*)(base + 0x50000100u) = __builtin_bswap32(n);
    }""",
    0x8264EF48: """
    uint32_t n = 0, at = uint32_t(ctx.r[5]);
    while (n < 500 && (base[at + 2 * n] || base[at + 2 * n + 1])) n++;
    *(uint32_t*)(base + uint32_t(ctx.r[3])) = __builtin_bswap32(n * 9);
    *(uint32_t*)(base + uint32_t(ctx.r[4])) = __builtin_bswap32(20);""",
    0x82475548: None,  # starts with an AVX instruction, see below
    0x82643430: "\n    ctx.r[3] = 1;",
    0x82641418: "\n    ctx.r[3] = 0x50020000;",
}

# A getter the way clang writes it for a processor with AVX: r3 = 0, f1 = 0.25, and not one plain instruction in
# the first 5 bytes, which a hook has to move. The first one's address counts from where it stands.
AVX_START = """extern "C" __attribute__((used)) const double kQuarter = 0.25;
__attribute__((naked)) PPC_FUNC(__imp__sub_82475548) {
    __asm__("vmovsd kQuarter(%rip), %xmm0\\n vmovsd %xmm0, 264(%rcx)\\n movq $0, 24(%rcx)\\n ret");
}"""


def main():
    hooks = {int(l, 16) for l in open(sys.argv[1]) if re.match(r"[0-9A-F]{8}$", l.strip())}
    code = set(hooks) | set(SPECIAL)
    for lua in pathlib.Path(sys.argv[2]).rglob("*.lua"):
        for text in re.findall(r"0x(82[0-9A-Fa-f]{6})\b", lua.read_text(encoding="utf-8", errors="replace")):
            va = int(text, 16)
            if 0x820D0000 <= va < 0x82780000 and va % 4 == 0:
                code.add(va)
    code.discard(0x82788EC4)  # an import
    code = sorted(code)
    out = ['#include "cpu/ppc_ops.h"']
    for va in code:
        out.append(f"PPC_FUNC(__imp__sub_{va:08X});\nPPC_EXTERN_FUNC(sub_{va:08X});")
    for va in code:
        if va == 0x82475548:
            out.append(f"PPC_WEAK_FUNC(sub_{va:08X}, __imp__sub_{va:08X})\n{AVX_START}")
            continue
        body = SPECIAL.get(va, "\n    ctx.f[1] = 0;" if va % 8 else "\n    ctx.r[3] = 0;")
        out.append(f"PPC_WEAK_FUNC(sub_{va:08X}, __imp__sub_{va:08X})\nPPC_FUNC(__imp__sub_{va:08X}) {{"
                   f"\n    ctx.r[11] = 0x{va:X}u; ctx.f[13] = ctx.f[1] + ctx.f[2]; ctx.r[12] = ctx.lr;{body}\n}}")
    out.append('extern "C" {\nconst PPCFuncMapping PPCFuncMappings[] = {')
    out += [f"    {{0x{va:X}u, sub_{va:08X}, __imp__sub_{va:08X}}}," for va in code]
    out.append('    {0, nullptr},\n};\nconst PPCImport PPCImports[] = {{"xboxkrnl.exe", 0xCC}, {"xam.xex", 0x191}, {nullptr, 0}};')
    exact = [int(sys.argv[3] == "before" and va in hooks and va != 0x82209E30) for va in code]
    out.append("const uint8_t PPCExactCallees[] = {" + ",".join(map(str, exact)) + "};")
    out.append('const uint32_t PPCEntryPoint = 0x827178B0u;\nconst char PPCUpdate[] = "";\n}')
    pathlib.Path(sys.argv[4]).write_text("\n".join(out) + "\n")
    pathlib.Path(sys.argv[4]).with_suffix(".def").write_text(
        "LIBRARY SaintsRow\nEXPORTS\n" + "".join(f"    {t} DATA\n" for t in (
            "PPCFuncMappings", "PPCImports", "PPCExactCallees", "PPCEntryPoint", "PPCUpdate")))
    pathlib.Path(sys.argv[4]).with_name("game.stubs").write_text("".join(f"{va:08X}\n" for va in code))


main()
