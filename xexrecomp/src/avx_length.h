#pragma once
#ifdef __cplusplus
extern "C" {
#endif
// hde64_disasm, which also knows instructions with a VEX or EVEX prefix (AVX, AVX2, BMI, FMA, AVX-512).
unsigned int avx_disasm(const void* code, void* hs);
#ifdef __cplusplus
}
#endif
