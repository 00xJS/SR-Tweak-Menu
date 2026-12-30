// What the loader has to know of SaintsRow-XEXRecomp's compiled game code: the layout of the
// processor context every recompiled function gets, and the tables SaintsRow.dll exports.
#pragma once
#include <stddef.h>
#include <stdint.h>

struct alignas(16) GuestVec { uint8_t bytes[16]; };
struct GuestCr { bool lt, gt, eq, so; };

struct GuestContext;
using GuestFunc = void(GuestContext& ctx, uint8_t* base);

struct alignas(64) GuestContext {
    uint64_t r[32];
    double f[32];
    GuestVec v[128];
    GuestCr cr[8];
    uint64_t ctr;
    uint64_t lr;
    uint8_t xer_ca, xer_ov, xer_so;
    uint32_t fpscr;
    uint32_t vscr_sat;
    uint64_t msr;
    uint32_t reserve_addr;
    uint64_t reserve_value;
    GuestFunc* const* table;
    GuestFunc* const* imports;
    uint32_t thread_handle;
    void* host;
};
static_assert(offsetof(GuestContext, f) == 256 && offsetof(GuestContext, v) == 512);
static_assert(offsetof(GuestContext, cr) == 2560 && offsetof(GuestContext, lr) == 2600);

// The same struct as text, as compiler\include\cpu\ppc_context.h has it, comments and spaces
// left out. If a later version of the port changes it, the loader stays off instead of guessing.
constexpr const char* kContextText =
    "structalignas(64)PPCContext{uint64_tr[32];doublef[32];PPCVecv[128];PPCCrcr[8];uint64_tctr;"
    "uint64_tlr;uint8_txer_ca;uint8_txer_ov;uint8_txer_so;uint32_tfpscr;uint32_tvscr_sat;"
    "uint64_tmsr;uint32_treserve_addr;uint64_treserve_value;PPCFunc*const*table;"
    "PPCFunc*const*imports;uint32_tthread_handle;void*host;};";

struct GuestMapping {
    uint32_t guest;
    GuestFunc* host;  // the port's own version of the function, else body
    GuestFunc* body;
};
struct GuestImport {
    const char* library;
    uint32_t ordinal;
};

constexpr uint32_t kEntryPoint = 0x827178B0;     // the USA disc's xex without a title update
constexpr uint32_t kStateFrame = 0x82209E30;     // once a frame
constexpr uint32_t kPadThunk = 0x82788EC4;       // the game's import of XamInputGetState
constexpr uint32_t kPadOrdinal = 0x191;          // in xam.xex
constexpr uint32_t kAllocateOrdinal = 0xCC;      // NtAllocateVirtualMemory in xboxkrnl.exe
constexpr uint32_t kMailbox = 0x00F00000, kMailboxSize = 0x10000;  // memory the menu's parts share
