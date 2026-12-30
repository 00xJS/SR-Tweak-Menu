// A stand-in for SaintsRow-XEXRecomp's SaintsRow.exe that goes through the same steps as far as the mod loader
// sees them: it asks winmm.dll for a finer timer, compiles its game code again if SaintsRow_built.txt says so
// (here: copies the second DLL), loads SaintsRow.dll and calls the game's frame. See run.sh.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>

#include <cstdio>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

#include "../src/guest.h"

static uint8_t* g_base;
static int g_frame;

static uint32_t Get(uint32_t va) { return __builtin_bswap32(*reinterpret_cast<uint32_t*>(g_base + va)); }
static void Put(uint32_t va, uint32_t v) { *reinterpret_cast<uint32_t*>(g_base + va) = __builtin_bswap32(v); }
static void PutF(uint32_t va, float f) { uint32_t v; memcpy(&v, &f, 4); Put(va, v); }
static void Commit(uint32_t va, size_t size) {
    if (!VirtualAlloc(g_base + va, size, MEM_COMMIT, PAGE_READWRITE)) std::printf("commit %08X failed\n", va);
}

// NtAllocateVirtualMemory
static void Allocate(GuestContext& ctx, uint8_t*) {
    uint32_t at = Get(uint32_t(ctx.r[3])), size = Get(uint32_t(ctx.r[4]));
    std::printf("game memory asked for: %08X, %X bytes, type %X, protect %X\n", at, size, uint32_t(ctx.r[5]), uint32_t(ctx.r[6]));
    Commit(at, size);
    ctx.r[3] = 0;
}

enum : uint16_t { kUp = 1, kDown = 2, kLeft = 4, kRight = 8, kRB = 0x200, kA = 0x1000, kB = 0x2000 };
static uint16_t Pad() {
    if (g_frame >= 20 && g_frame < 30) return kRB;
    if (g_frame >= 30 && g_frame < 34) return kRB | kDown;    // opens the menu
    if (g_frame >= 60 && g_frame < 62) return kDown;
    if (g_frame >= 80 && g_frame < 82) return kA;             // the second row: switches it
    if (g_frame >= 100 && g_frame < 102) return kRB;          // next tab
    if (g_frame >= 120 && g_frame < 122) return kB;           // closes it
    // RB first and Down 50 and 250 ms later: closes, opens and closes the menu, and RB let go changes no tab
    if (g_frame >= 200 && g_frame < 210) return kRB;
    if (g_frame >= 210 && g_frame < 214) return kRB | kDown;
    if (g_frame >= 214 && g_frame < 218) return kRB;
    if (g_frame >= 230 && g_frame < 280) return kRB;
    if (g_frame >= 280 && g_frame < 284) return kRB | kDown;
    if (g_frame >= 300 && g_frame < 350) return kRB;
    if (g_frame >= 350 && g_frame < 354) return kRB | kDown;
    return 0;
}
// XamInputGetState
static void PadState(GuestContext& ctx, uint8_t* base) {
    uint8_t* s = base + uint32_t(ctx.r[5]);
    memset(s, 0, 16);
    uint16_t b = Pad();
    s[4] = uint8_t(b >> 8);
    s[5] = uint8_t(b);
    if (g_frame > 140) s[12] = 0x7F, s[13] = 0xFF;  // right stick to the right
    ctx.r[3] = 0;
}

static void Tap(WORD key, bool down) {
    INPUT in{};
    in.type = INPUT_KEYBOARD;
    in.ki.wVk = key;
    in.ki.wScan = WORD(MapVirtualKeyW(key, MAPVK_VK_TO_VSC));
    in.ki.dwFlags = down ? 0 : KEYEVENTF_KEYUP;
    SendInput(1, &in, sizeof in);
}

// another of the game's threads, in functions the probe mod hooks
static GuestFunc* g_side = nullptr;
static volatile bool g_stop = false;
static volatile long g_side_calls = 0;
static DWORD WINAPI Side(void*) {
    static GuestContext ctx{};
    ctx.r[1] = 0x70180000;
    while (!g_stop) {
        ctx.r[3] = 5;
        g_side(ctx, g_base);
        if (ctx.r[3] != 1007) std::printf("side thread got %llu\n", ctx.r[3]);
        InterlockedIncrement(&g_side_calls);
        if (g_side_calls % 50 == 0) Sleep(1);
    }
    return 0;
}

// closes the loader's message, as the player would, and prints it
static DWORD WINAPI PressOk(void*) {
    for (int i = 0; i < 100; i++, Sleep(50)) {
        HWND box = FindWindowW(L"#32770", nullptr);
        if (!box) continue;
        wchar_t text[1024] = L"";
        for (HWND c = GetWindow(box, GW_CHILD); c; c = GetWindow(c, GW_HWNDNEXT))
            if (GetWindowTextW(c, text, 1024) > 40) break;
        std::printf("message: %ls\n", text);
        PostMessageW(box, WM_COMMAND, IDOK, 0);
        return 0;
    }
    return 0;
}

int main(int argc, char** argv) {
    HANDLE ok = CreateThread(nullptr, 0, PressOk, nullptr, 0, nullptr);
    timeBeginPeriod(1);
    (void)ok;
    std::string line;
    std::getline(std::ifstream("SaintsRow_built.txt") >> std::ws, line);
    if (line != "current") {
        std::printf("compiling the game code again (stamp: %s)\n", line.c_str());
        CopyFileW(L"compiler\\after.dll", L"SaintsRow.dll", FALSE);
        HANDLE f = CreateFileW(L"SaintsRow.dll", GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, 0, nullptr);
        FILETIME now;
        GetSystemTimeAsFileTime(&now);
        SetFileTime(f, nullptr, nullptr, &now);
        CloseHandle(f);
        std::ofstream("SaintsRow_built.txt") << "current\n";
    }
    HMODULE dll = LoadLibraryW(L"SaintsRow.dll");
    if (!dll) return std::printf("no game code, error %lu\n", GetLastError()), 1;
    auto* map = reinterpret_cast<const GuestMapping*>(reinterpret_cast<void*>(GetProcAddress(dll, "PPCFuncMappings")));
    GuestFunc* frame = nullptr;
    for (auto* m = map; m->host; m++) {
        if (m->guest == kStateFrame) frame = m->host;
        if (m->guest == 0x82406D48) g_side = m->host;
    }

    g_base = static_cast<uint8_t*>(VirtualAlloc(nullptr, 1ull << 32, MEM_RESERVE, PAGE_NOACCESS));
    Commit(0x82000000, 0x1C00000);
    Commit(0x70000000, 0x200000);  // stack
    Commit(0x50000000, 0x40000);   // the test's own
    Commit(0x40000000, 0x20000);   // the player
    Put(0x8309ABEC, 0x40000000);
    Put(0x40000000 + 72, 1);
    Put(0x40000000 + 1908, 1000);
    PutF(0x40000000 + 1912, 400);
    // the game's fonts, one picture and the HUD's scale, or the menu waits for them
    for (uint32_t va = 0x827D6D10; va <= 0x827D6D20; va += 4) Put(va, 1);
    Put(0x8370DD60, 4);
    Put(0x832B61CC, 4);
    Put(0x832B6024, 0x50030000);
    Put(0x50030004, 0x50030100);
    Put(0x50030104, 0x01000100);
    for (int i = 0; i < 5; i++) Put(0x82FF5EC8 + 20 + 4 * i, i < 3 ? 0 : 64);
    PutF(0x82FFB4E8, 1);
    PutF(0x82FFB4EC, 1);

    WNDCLASSW wc{};
    wc.lpfnWndProc = DefWindowProcW;
    wc.hInstance = GetModuleHandleW(nullptr);
    wc.lpszClassName = L"SaintsRow";
    RegisterClassW(&wc);
    HWND window = CreateWindowW(L"SaintsRow", L"test", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 0, 0, 400, 300, nullptr, nullptr, wc.hInstance, nullptr);
    SetForegroundWindow(window);

    static GuestFunc* imports[] = {Allocate, PadState, nullptr};
    static GuestContext ctx{};
    ctx.r[1] = 0x70100000;
    ctx.imports = imports;
    int frames = argc > 1 ? atoi(argv[1]) : 370;
    std::string shown;
    LARGE_INTEGER a, b, f;
    double worst = 0, sum = 0;
    QueryPerformanceFrequency(&f);
    for (g_frame = 0; g_frame < frames; g_frame++) {
        MSG m;
        while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&m);
        if (g_frame == 150) Tap(VK_F9, true);
        if (g_frame == 155) Tap(VK_F9, false);
        if (g_frame == 170) Tap(VK_DOWN, true);
        if (g_frame == 175) std::printf("frame 175: the menu is open and Down is held, the game sees it as %s\n",
                                        GetAsyncKeyState(VK_DOWN) & 0x8000 ? "HELD" : "not held");
        if (g_frame == 176) Tap(VK_DOWN, false);
        Put(0x50000100, 0);
        QueryPerformanceCounter(&a);
        frame(ctx, g_base);
        QueryPerformanceCounter(&b);
        double ms = double(b.QuadPart - a.QuadPart) * 1000 / double(f.QuadPart);
        if (g_frame > 5) sum += ms, worst = ms > worst ? ms : worst;
        if (g_frame == 1 && g_side) CreateThread(nullptr, 0, Side, nullptr, 0, nullptr);
        if (g_frame == 0) std::printf("first frame, with the mods' start: %.0f ms\n", ms);
        std::string text(reinterpret_cast<char*>(g_base + 0x50000200), Get(0x50000100));
        if (text != shown && (g_frame % 10 == 5 || text.empty())) {
            std::printf("---- frame %d, buttons the game got %04X\n%s", g_frame, Get(0x50000004) >> 16, text.c_str());
            shown = text;
        }
        if (g_frame == 195 || g_frame == 225 || g_frame == 295 || g_frame == 365)
            std::printf("frame %d: the menu is %s\n", g_frame, text.empty() ? "closed" : "open");
        if (ctx.r[1] != 0x70100000) return std::printf("the stack pointer is off: %llX\n", ctx.r[1]), 1;
        Sleep(5);
    }
    g_stop = true;
    std::printf("another thread ran %ld hooked calls\n", g_side_calls);
    std::printf("a frame took %.2f ms on average, %.2f at worst\nEND\n", sum / (frames - 6), worst);
    std::fflush(stdout);
    TerminateProcess(GetCurrentProcess(), 0);
}
