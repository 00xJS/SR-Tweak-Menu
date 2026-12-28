// The length of AVX instructions, for MinHook. In 64-bit code C5, C4 and 62 always start one:
//   C5 P1, C4 P1 P2 or 62 P1 P2 P3, then opcode, ModRM, SIB, displacement and for some an 8-bit constant.
// What MinHook needs for moving one is filled in: length, ModRM, and the displacement if it is relative to rip.
#include "avx_length.h"

#include <string.h>

#include "hde64.h"

static int HasConstant(int map, uint8_t op) {
    if (map == 3) return 1;
    return map == 1 && ((op >= 0x70 && op <= 0x73) || op == 0xC2 || (op >= 0xC4 && op <= 0xC6));
}

unsigned int avx_disasm(const void* code, void* out) {
    const uint8_t* start = code;
    const uint8_t* p = start;
    hde64s* hs = out;
    int map;
    if (*p == 0xC5) {
        map = 1;
        p += 2;
    } else if (*p == 0xC4) {
        map = p[1] & 0x1F;
        p += 3;
    } else if (*p == 0x62) {
        map = p[1] & 7;
        p += 4;
    } else {
        return hde64_disasm(code, hs);
    }
    memset(hs, 0, sizeof *hs);
    hs->opcode = *start;
    uint8_t op = *p++;
    if (map == 1 && op == 0x77) return hs->len = (uint8_t)(p - start);  // vzeroupper, vzeroall
    if (map < 1 || map > 6 || map == 4) {
        hs->flags = F_ERROR | F_ERROR_OPCODE;
        return hs->len = 1;
    }
    uint8_t modrm = *p++;
    int mod = modrm >> 6, rm = modrm & 7, displacement = mod == 1 ? 1 : mod == 2 ? 4 : 0;
    hs->flags = F_MODRM;
    hs->modrm = modrm;
    if (mod != 3 && rm == 4) {
        uint8_t sib = *p++;
        if (mod == 0 && (sib & 7) == 5) displacement = 4;
    } else if (mod == 0 && rm == 5) {
        displacement = 4;
    }
    if (displacement == 4) {
        memcpy(&hs->disp.disp32, p, 4);
        hs->flags |= F_DISP32;
    }
    p += displacement;
    if (HasConstant(map, op)) {
        hs->imm.imm8 = *p++;
        hs->flags |= F_IMM8;
    }
    return hs->len = (uint8_t)(p - start);
}
