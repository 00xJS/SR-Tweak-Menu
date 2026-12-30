// Runs SR Tweak Menu (and other Lua script mods written for Saints Reborn's mod loader) in
// SaintsRow-XEXRecomp, which has no script mods of its own.
//
// Windows loads this file as winmm.dll from the game's folder. It passes every winmm call on to
// Windows, and when the game makes its first one, before it looks at its compiled game code:
//   1. adds the functions the mods hook to compiler\config\game.overrides, the port's own list of
//      functions that may be replaced, and has the port compile the game code again if that is new
//   2. waits for SaintsRow.dll, checks that it is the game version the mods are written for
//   3. starts mods\<mod>\main.lua on the game's first frame, with the `wml` functions it needs
// Nothing of the port or the game is changed besides that list. The log is mods\wml.log.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <map>
#include <memory>
#include <mutex>
#include <set>
#include <sstream>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

#include "MinHook.h"
#include "guest.h"
#include "lua_paths.h"
extern "C" {
#include "lauxlib.h"
#include "lua.h"
#include "lualib.h"
}

namespace fs = std::filesystem;

namespace {

fs::path g_game_dir, g_mods_dir;

// ---------------------------------------------------------------- text and log
std::string Utf8(const std::wstring& w) {
    int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), int(w.size()), nullptr, 0, nullptr, nullptr);
    std::string s(n, 0);
    WideCharToMultiByte(CP_UTF8, 0, w.data(), int(w.size()), s.data(), n, nullptr, nullptr);
    return s;
}
std::wstring Wide(const char* s) {
    int n = MultiByteToWideChar(CP_UTF8, 0, s, -1, nullptr, 0);
    std::wstring w(n > 0 ? n : 1, 0);
    MultiByteToWideChar(CP_UTF8, 0, s, -1, w.data(), n);
    w.resize(wcslen(w.c_str()));
    return w;
}

std::mutex g_log_mutex;
FILE* g_log = nullptr;

void LogLine(const std::string& who, const std::string& text) {
    std::lock_guard<std::mutex> lock(g_log_mutex);
    if (!g_log) return;
    SYSTEMTIME t;
    GetLocalTime(&t);
    std::fprintf(g_log, "%02d:%02d:%02d [%s] %s\n", t.wHour, t.wMinute, t.wSecond, who.c_str(), text.c_str());
    std::fflush(g_log);
}
__attribute__((format(__MINGW_PRINTF_FORMAT, 1, 2))) void Log(const char* format, ...) {
    char text[1024];
    va_list args;
    va_start(args, format);
    std::vsnprintf(text, sizeof text, format, args);
    va_end(args);
    LogLine("WML", text);
}

std::string ReadFile(const fs::path& path) {
    std::ifstream f(path, std::ios::binary);
    return {std::istreambuf_iterator<char>(f), {}};
}

// one hexadecimal address per line; # and ; start a remark
std::set<uint32_t> ReadAddresses(const fs::path& path) {
    std::set<uint32_t> out;
    std::istringstream in(ReadFile(path));
    for (std::string line; std::getline(in, line);) {
        line.resize(std::min(line.find_first_of("#;"), line.size()));
        char* end = nullptr;
        uint32_t va = uint32_t(std::strtoul(line.c_str(), &end, 16));
        if (end != line.c_str() && va) out.insert(va);
    }
    return out;
}

// ---------------------------------------------------------------- mods
struct ModInfo {
    std::string name;
    fs::path folder;
    std::vector<std::pair<std::string, std::string>> settings;
};
std::vector<ModInfo> g_mods;

std::string Trim(const std::string& s) {
    size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
    return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}

bool ReadMod(const fs::path& folder, ModInfo& mod) {
    std::error_code ec;
    if (!fs::is_regular_file(folder / "mod.ini", ec) || !fs::is_regular_file(folder / "main.lua", ec)) return false;
    mod.folder = folder;
    mod.name = Utf8(folder.filename().wstring());
    std::istringstream in(ReadFile(folder / "mod.ini"));
    std::string section;
    for (std::string line; std::getline(in, line);) {
        line = Trim(line);
        if (line.empty() || line[0] == ';' || line[0] == '#') continue;
        if (line[0] == '[') {
            section = line.substr(1, line.find(']') - 1);
            continue;
        }
        size_t eq = line.find('=');
        if (eq == std::string::npos) continue;
        std::string key = Trim(line.substr(0, eq)), value = Trim(line.substr(eq + 1));
        if (section == "mod" && key == "name") mod.name = value;
        if (section == "settings") mod.settings.emplace_back(key, value);
    }
    return true;
}

void FindMods() {
    std::error_code ec;
    std::vector<fs::path> folders;
    for (auto& e : fs::directory_iterator(g_mods_dir, ec))
        if (e.is_directory(ec)) folders.push_back(e.path());
    std::sort(folders.begin(), folders.end());
    for (auto& folder : folders) {
        ModInfo mod;
        if (ReadMod(folder, mod)) g_mods.push_back(std::move(mod));
    }
}

// ---------------------------------------------------------------- the port's list of replaceable functions
fs::path CompilerDir() { return g_game_dir / "compiler"; }
fs::path GameDll() { return g_game_dir / "SaintsRow.dll"; }
fs::path LearnedFile() { return g_mods_dir / "wml_hooks.txt"; }   // hooks a mod asked for that no hooks.txt names
fs::path BuiltFile() { return g_mods_dir / "wml_built.txt"; }     // the game code last seen working, and its list

std::set<uint32_t> g_replaceable;  // functions this game code was compiled to have replaced
bool g_code_usable = false;

std::string DllMark() {
    WIN32_FILE_ATTRIBUTE_DATA d{};
    if (!GetFileAttributesExW(GameDll().c_str(), GetFileExInfoStandard, &d)) return "none";
    char s[64];
    std::snprintf(s, sizeof s, "%08lX%08lX %08lX%08lX", d.nFileSizeHigh, d.nFileSizeLow, d.ftLastWriteTime.dwHighDateTime,
                  d.ftLastWriteTime.dwLowDateTime);
    return s;
}

// struct PPCContext of the port's header without remarks and white space
std::string ContextText() {
    std::string text = ReadFile(CompilerDir() / "include" / "cpu" / "ppc_context.h");
    size_t at = text.find("struct alignas(64) PPCContext {");
    if (at == std::string::npos) return "";
    size_t end = text.find("};", at);
    if (end == std::string::npos) return "";
    std::string out;
    std::istringstream in(text.substr(at, end + 2 - at));
    for (std::string line; std::getline(in, line);) {
        line.resize(std::min(line.find("//"), line.size()));
        for (char c : line)
            if (!isspace(uint8_t(c))) out += c;
    }
    return out;
}

void RequestRebuild() {
    // The port compares this line with the game and the program; any other text means "compile again". Releases up
    // to V2 keep it in the compiler's work folder.
    const char* line = "SR Tweak Menu added functions\n";
    std::ofstream(g_game_dir / "SaintsRow_built.txt", std::ios::binary) << line;
    std::error_code ec;
    fs::path work = CompilerDir() / "work" / "SaintsRow";
    if (fs::is_directory(work, ec)) std::ofstream(work / "built.txt", std::ios::binary) << line;
}

// The port offers to delete its compiler folder once the game is prepared, so many players won't have it. The log
// alone would leave them guessing. The game waits in wWinMain meanwhile, before it has a window.
void TellCompilerMissing() {
    if (std::wcsstr(GetCommandLineW(), L"--relaunched")) return;  // said before the relaunch
    // The port sets this right after and couldn't any more once a window was open.
    using SetAwareness = BOOL(WINAPI*)(HANDLE);
    if (auto set = reinterpret_cast<SetAwareness>(reinterpret_cast<void*>(
            GetProcAddress(GetModuleHandleW(L"user32.dll"), "SetProcessDpiAwarenessContext"))))
        set(reinterpret_cast<HANDLE>(intptr_t(-4)));  // DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2
    std::wstring name = Wide(g_mods[0].name.c_str());
    std::wstring text = name +
        L" can't start, because the game's \"compiler\" folder is missing.\n\n"
        L"To fix it:\n"
        L"1. Close the game.\n"
        L"2. Extract the SaintsRow-XEXRecomp download over the game's folder again.\n"
        L"3. Start the game and let it finish preparing.\n"
        L"4. Leave the box \"Delete the compiler files\" empty and press Start.\n\n"
        L"The game starts without the menu now.";
    MessageBoxW(nullptr, text.c_str(), name.c_str(), MB_OK | MB_ICONWARNING | MB_SETFOREGROUND);
}

void PrepareOverrides() {
    std::set<uint32_t> wanted = ReadAddresses(LearnedFile());
    for (auto& mod : g_mods) wanted.merge(ReadAddresses(mod.folder / "hooks.txt"));

    std::error_code ec;
    fs::path config = CompilerDir() / "config";
    fs::path overrides = config / "game.overrides";
    if (!fs::exists(CompilerDir() / "clang.exe", ec) || !fs::exists(overrides, ec)) {
        // Fine if the player deleted the compiler after the game code was built with everything in place.
        std::string built = ReadFile(BuiltFile());
        std::istringstream in(built);
        std::string mark;
        std::getline(in, mark);
        if (Trim(mark) == DllMark()) {
            for (std::string va; in >> va;) g_replaceable.insert(uint32_t(std::strtoul(va.c_str(), nullptr, 16)));
            g_code_usable = true;
            Log("no compiler folder; using the game code built before");
            return;
        }
        Log("OFF: the compiler folder is missing, so the game code can't be prepared for the mods. Extract "
            "SaintsRow-XEXRecomp over this folder again and start the game once more.");
        TellCompilerMissing();
        return;
    }
    if (ContextText() != kContextText) {
        Log("OFF: this version of SaintsRow-XEXRecomp lays its processor context out differently. The mods need an update.");
        return;
    }
    std::set<uint32_t> known = ReadAddresses(config / "game.stubs");
    std::set<uint32_t> listed = ReadAddresses(overrides);
    std::vector<uint32_t> missing;
    for (uint32_t va : wanted) {
        if (listed.count(va)) continue;
        if (va == kPadThunk) continue;  // hooked another way, see HookPad
        if (known.count(va)) missing.push_back(va);
        else Log("%08X is no function of this game version, left out", va);
    }
    bool rebuild = false;
    if (!missing.empty()) {
        fs::copy_file(overrides, config / "game.overrides.before-mods", fs::copy_options::skip_existing, ec);
        std::string text = ReadFile(overrides);
        if (!text.empty() && text.back() != '\n') text += '\n';
        for (uint32_t va : missing) {
            char line[16];
            std::snprintf(line, sizeof line, "%08X\n", va);
            text += line;
        }
        fs::path fresh = config / "game.overrides.new";
        std::ofstream f(fresh, std::ios::binary);
        f << text;
        f.close();
        if (f) fs::rename(fresh, overrides, ec);
        if (!f || ec) {
            Log("OFF: could not write compiler\\config\\game.overrides");
            return;
        }
        listed.insert(missing.begin(), missing.end());
        rebuild = true;
        Log("%zu functions added to compiler\\config\\game.overrides", missing.size());
    }
    // Also when an earlier start was closed before it had compiled everything.
    auto list_time = fs::last_write_time(overrides, ec);
    auto dll_time = fs::last_write_time(GameDll(), ec);
    if (!ec && dll_time < list_time) rebuild = true;
    if (rebuild) {
        Log("the game code is compiled again now, once; this takes some minutes");
        RequestRebuild();
    }
    g_replaceable = listed;
    g_code_usable = true;
}

// ---------------------------------------------------------------- game memory
uint8_t* g_base = nullptr;
std::vector<uint8_t> g_private_mailbox;  // used only if the game can't give us kMailbox

extern "C" {
extern const uint8_t safe_begin[], safe_end[], safe_fail[];
uint32_t safe_read8(const void*);
uint32_t safe_read16(const void*);
uint32_t safe_read32(const void*);
void safe_write8(void*, uint32_t);
void safe_write16(void*, uint32_t);
void safe_write32(void*, uint32_t);
}

std::atomic<int> g_faults{0};
LONG CALLBACK OnFault(EXCEPTION_POINTERS* e) {
    auto* record = e->ExceptionRecord;
    auto ip = reinterpret_cast<const uint8_t*>(e->ContextRecord->Rip);
    if (record->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || ip < safe_begin || ip >= safe_end)
        return EXCEPTION_CONTINUE_SEARCH;
    e->ContextRecord->Rip = reinterpret_cast<DWORD64>(safe_fail);
    if (g_faults.fetch_add(1) < 20 && record->NumberParameters >= 2)
        Log("a mod %s memory the game doesn't have, at %08X", record->ExceptionInformation[0] ? "wrote to" : "read",
            uint32_t(record->ExceptionInformation[1] - reinterpret_cast<ULONG_PTR>(g_base)));
    return EXCEPTION_CONTINUE_EXECUTION;
}

uint8_t* Host(uint32_t va) {
    if (!g_private_mailbox.empty() && va - kMailbox < kMailboxSize) return g_private_mailbox.data() + (va - kMailbox);
    return g_base + va;
}
uint32_t Read32(uint32_t va) { return safe_read32(Host(va)); }
void Write32(uint32_t va, uint32_t v) { safe_write32(Host(va), v); }

// ---------------------------------------------------------------- keys
decltype(&GetAsyncKeyState) g_real_key_state = GetAsyncKeyState;
std::array<std::atomic<bool>, 256> g_taken{}, g_forced{};
std::array<bool, 256> g_down{}, g_was_down{};

bool Focused() {
    DWORD process = 0;
    GetWindowThreadProcessId(GetForegroundWindow(), &process);
    return process == GetCurrentProcessId();
}
// what the game sees
SHORT WINAPI KeyStateForGame(int vk) {
    if (vk >= 0 && vk < 256) {
        if (g_forced[vk]) return SHORT(0x8000);
        if (g_taken[vk]) return 0;
    }
    return g_real_key_state(vk);
}
void UpdateKeys() {
    bool focused = Focused();
    g_was_down = g_down;
    for (int vk = 1; vk < 256; vk++) g_down[vk] = focused && (g_real_key_state(vk) & 0x8000);
}

int KeyFromName(std::string name) {
    for (char& c : name) c = char(toupper(uint8_t(c)));
    if (name.size() == 1 && isalnum(uint8_t(name[0]))) return name[0];
    int n = 0;
    char rest = 0;
    if (std::sscanf(name.c_str(), "F%d%c", &n, &rest) == 1 && n >= 1 && n <= 24) return VK_F1 + n - 1;
    if (std::sscanf(name.c_str(), "NUMPAD%d%c", &n, &rest) == 1 && n >= 0 && n <= 9) return VK_NUMPAD0 + n;
    static const std::map<std::string, int> names = {
        {"SPACE", VK_SPACE}, {"ENTER", VK_RETURN}, {"RETURN", VK_RETURN}, {"ESC", VK_ESCAPE}, {"ESCAPE", VK_ESCAPE},
        {"TAB", VK_TAB}, {"BACKSPACE", VK_BACK}, {"SHIFT", VK_SHIFT}, {"CTRL", VK_CONTROL}, {"CONTROL", VK_CONTROL},
        {"ALT", VK_MENU}, {"UP", VK_UP}, {"DOWN", VK_DOWN}, {"LEFT", VK_LEFT}, {"RIGHT", VK_RIGHT},
        {"INSERT", VK_INSERT}, {"DELETE", VK_DELETE}, {"HOME", VK_HOME}, {"END", VK_END}, {"PAGEUP", VK_PRIOR},
        {"PAGEDOWN", VK_NEXT}, {"PLUS", VK_OEM_PLUS}, {"MINUS", VK_OEM_MINUS}};
    auto it = names.find(name);
    return it == names.end() ? 0 : it->second;
}

// ---------------------------------------------------------------- mouse and right stick, for the free camera
constexpr double kMouseRadians = 0.0022;  // per count
constexpr double kStickRadians = 2.6;     // per second, stick held all the way
constexpr int kStickDead = 8000;

std::mutex g_look_mutex;
double g_look_x = 0, g_look_y = 0;  // radians since the last mouse_look; right and up are positive
std::atomic<int> g_stick_x{0}, g_stick_y{0};
WNDPROC g_game_window = nullptr;

LRESULT CALLBACK WindowProc(HWND window, UINT message, WPARAM wp, LPARAM lp) {
    if (message == WM_INPUT) {
        RAWINPUT in;
        UINT size = sizeof in;
        if (GetRawInputData(reinterpret_cast<HRAWINPUT>(lp), RID_INPUT, &in, &size, sizeof(RAWINPUTHEADER)) != UINT(-1) &&
            in.header.dwType == RIM_TYPEMOUSE && !(in.data.mouse.usFlags & MOUSE_MOVE_ABSOLUTE)) {
            std::lock_guard<std::mutex> lock(g_look_mutex);
            g_look_x += in.data.mouse.lLastX * kMouseRadians;
            g_look_y -= in.data.mouse.lLastY * kMouseRadians;
        }
    }
    return CallWindowProcW(g_game_window, window, message, wp, lp);
}
BOOL CALLBACK TakeWindow(HWND window, LPARAM) {
    DWORD process = 0;
    GetWindowThreadProcessId(window, &process);
    wchar_t name[32] = L"";
    GetClassNameW(window, name, 32);
    if (process != GetCurrentProcessId() || wcscmp(name, L"SaintsRow")) return TRUE;
    // The old procedure is stored first: messages arrive on the window's own thread.
    g_game_window = reinterpret_cast<WNDPROC>(GetWindowLongPtrW(window, GWLP_WNDPROC));
    SetWindowLongPtrW(window, GWLP_WNDPROC, reinterpret_cast<LONG_PTR>(WindowProc));
    return FALSE;
}
void UpdateLook() {
    static ULONGLONG last = GetTickCount64();
    static int wait = 0;
    ULONGLONG now = GetTickCount64();
    double seconds = std::min<ULONGLONG>(now - last, 100) / 1000.0;
    last = now;
    auto push = [&](int v) {
        int size = std::abs(v);
        if (size <= kStickDead) return 0.0;
        double part = double(size - kStickDead) / (32767 - kStickDead);
        return (v < 0 ? -1 : 1) * std::min(part, 1.0) * kStickRadians * seconds;
    };
    {
        std::lock_guard<std::mutex> lock(g_look_mutex);
        g_look_x += push(g_stick_x);
        g_look_y += push(g_stick_y);
    }
    if (!g_game_window && wait-- <= 0) {
        wait = 60;
        EnumWindows(TakeWindow, 0);
    }
}

// ---------------------------------------------------------------- the game's functions
struct GameFunction {
    GuestFunc* host;
    GuestFunc* body;
    bool exact;
};
std::unordered_map<uint32_t, GameFunction> g_functions;
const GuestImport* g_imports = nullptr;

int ImportSlot(const char* library, uint32_t ordinal) {
    for (int i = 0; g_imports && g_imports[i].library; i++)
        if (g_imports[i].ordinal == ordinal && !strcmp(g_imports[i].library, library)) return i;
    return -1;
}

// ---------------------------------------------------------------- Lua mods
constexpr int kMaxErrorsLogged = 20;

struct LuaMod {
    ModInfo info;
    lua_State* L = nullptr;
    std::recursive_mutex mutex;
    int depth = 0;  // how often the thread that has the mutex took it
    std::unordered_map<DWORD, lua_State*> threads;  // the Lua thread each of the game's threads runs hooks on
    std::vector<int> frame_callbacks;
    int errors = 0;
};
std::vector<std::unique_ptr<LuaMod>> g_lua_mods;

struct Lock {
    LuaMod* mod;
    explicit Lock(LuaMod* m) : mod(m) {
        mod->mutex.lock();
        mod->depth++;
    }
    ~Lock() {
        mod->depth--;
        mod->mutex.unlock();
    }
    Lock(const Lock&) = delete;
};
// The game's own code runs without the mod's lock, or two of its threads could wait for each other.
// Hooks that run inside it use the Lua thread that made the call.
struct InGameCode {
    LuaMod* mod;
    lua_State* before;
    int depth;
    InGameCode(LuaMod* m, lua_State* L) : mod(m), depth(m->depth) {
        lua_State*& mine = mod->threads[GetCurrentThreadId()];
        before = mine;
        mine = L;
        mod->depth = 0;
        for (int i = 0; i < depth; i++) mod->mutex.unlock();
    }
    ~InGameCode() {
        for (int i = 0; i < depth; i++) mod->mutex.lock();
        mod->depth = depth;
        mod->threads[GetCurrentThreadId()] = before;
    }
    InGameCode(const InGameCode&) = delete;
};

struct Handler {
    LuaMod* mod;
    int function;
    const Handler* older;  // what call_original runs, null for the game's own function
};
struct Hook {
    uint32_t address = 0;
    GuestFunc* original = nullptr;
    std::atomic<const Handler*> newest{nullptr};
};
constexpr size_t kMaxHooks = 512;
std::array<Hook, kMaxHooks> g_hooks;
size_t g_hook_count = 0;
std::unordered_map<uint32_t, Hook*> g_hook_at;
std::recursive_mutex g_hook_mutex;
bool g_batch = false;
bool g_started = false;

struct HookContext {
    GuestContext* ctx;
    uint8_t* base;
    LuaMod* mod;
    const Hook* hook;
    const Handler* handler;
};
constexpr const char* kContextMeta = "wml.context";

void ReportError(LuaMod* mod, lua_State* L, const char* where) {
    const char* message = lua_tostring(L, -1);
    if (mod->errors < kMaxErrorsLogged) {
        LogLine(mod->info.name, std::string("Lua error in ") + where + ": " + (message ? message : "?"));
        if (++mod->errors == kMaxErrorsLogged) LogLine(mod->info.name, "more errors are not logged");
    }
    lua_pop(L, 1);
}
int Traceback(lua_State* L) {
    const char* message = lua_tostring(L, 1);
    luaL_traceback(L, L, message ? message : "?", 1);
    return 1;
}

void RunFrom(const Hook& hook, const Handler* handler, GuestContext& ctx, uint8_t* base) {
    if (!handler) return hook.original(ctx, base);
    LuaMod* mod = handler->mod;
    Lock lock(mod);
    lua_State*& mine = mod->threads[GetCurrentThreadId()];
    if (!mine) {
        mine = lua_newthread(mod->L);
        luaL_ref(mod->L, LUA_REGISTRYINDEX);  // keeps it alive
    }
    lua_State* L = mine;
    if (!lua_checkstack(L, 16)) return;
    int top = lua_gettop(L);
    lua_pushcfunction(L, Traceback);
    auto* c = static_cast<HookContext*>(lua_newuserdatauv(L, sizeof(HookContext), 0));
    *c = {&ctx, base, mod, &hook, handler};
    luaL_setmetatable(L, kContextMeta);
    lua_rawgeti(L, LUA_REGISTRYINDEX, handler->function);
    lua_pushvalue(L, top + 2);  // the first copy keeps the object alive until it's marked as over
    if (lua_pcall(L, 1, 0, top + 1) != LUA_OK) {
        char where[32];
        std::snprintf(where, sizeof where, "hook %08X", hook.address);
        ReportError(mod, L, where);
    }
    c->ctx = nullptr;
    lua_settop(L, top);
}

void OnFrameStart(GuestContext& ctx, uint8_t* base);
void OnFrameEnd();

void RunHook(const Hook& hook, GuestContext& ctx, uint8_t* base) {
    static thread_local int in_frame = 0;
    bool frame = hook.address == kStateFrame && !in_frame;
    if (frame) {
        in_frame = 1;
        OnFrameStart(ctx, base);
    }
    RunFrom(hook, hook.newest.load(std::memory_order_acquire), ctx, base);
    if (frame) {
        OnFrameEnd();
        in_frame = 0;
    }
}

template <size_t I>
void Thunk(GuestContext& ctx, uint8_t* base) {
    RunHook(g_hooks[I], ctx, base);
}
template <size_t... I>
constexpr std::array<GuestFunc*, sizeof...(I)> MakeThunks(std::index_sequence<I...>) {
    return {&Thunk<I>...};
}
constexpr auto kThunks = MakeThunks(std::make_index_sequence<kMaxHooks>{});

void Learn(uint32_t address) {
    std::set<uint32_t> known = ReadAddresses(LearnedFile());
    if (!known.insert(address).second) return;
    std::ofstream f(LearnedFile(), std::ios::app);
    char line[16];
    std::snprintf(line, sizeof line, "%08X\n", address);
    f << line;
}

// The hook on a function, made if there is none yet; null and a reason if it can't be hooked.
Hook* HookAt(uint32_t address, std::string& why) {
    auto known = g_hook_at.find(address);
    if (known != g_hook_at.end()) return known->second;
    auto function = g_functions.find(address);
    if (function == g_functions.end()) {
        why = "the game has no function there";
        return nullptr;
    }
    if (function->second.exact || !g_replaceable.count(address)) {
        Learn(address);
        why = "the game code isn't built for it yet, the next start does that";
        return nullptr;
    }
    if (g_hook_count == kMaxHooks) {
        why = "too many hooks";
        return nullptr;
    }
    Hook& hook = g_hooks[g_hook_count];
    void* target = reinterpret_cast<void*>(function->second.body);
    MH_STATUS status = MH_CreateHook(target, reinterpret_cast<void*>(kThunks[g_hook_count]),
                                     reinterpret_cast<void**>(&hook.original));
    if (status == MH_OK) status = g_batch ? MH_QueueEnableHook(target) : MH_EnableHook(target);
    if (status != MH_OK) {
        why = MH_StatusToString(status);
        return nullptr;
    }
    hook.address = address;
    g_hook_count++;
    g_hook_at[address] = &hook;
    return &hook;
}

HookContext* CheckContext(lua_State* L) {
    auto* c = static_cast<HookContext*>(luaL_checkudata(L, 1, kContextMeta));
    if (!c->ctx) luaL_error(L, "the context can only be used inside its hook call");
    return c;
}
int CheckRegister(lua_State* L) {
    lua_Integer n = luaL_checkinteger(L, 2);
    luaL_argcheck(L, n >= 0 && n < 32, 2, "registers go from 0 to 31");
    return int(n);
}
int CtxR(lua_State* L) {
    auto* c = CheckContext(L);
    lua_pushinteger(L, lua_Integer(c->ctx->r[CheckRegister(L)]));
    return 1;
}
int CtxSetR(lua_State* L) {
    auto* c = CheckContext(L);
    c->ctx->r[CheckRegister(L)] = uint64_t(luaL_checkinteger(L, 3));
    return 0;
}
int CtxF(lua_State* L) {
    auto* c = CheckContext(L);
    lua_pushnumber(L, c->ctx->f[CheckRegister(L)]);
    return 1;
}
int CtxSetF(lua_State* L) {
    auto* c = CheckContext(L);
    c->ctx->f[CheckRegister(L)] = luaL_checknumber(L, 3);
    return 0;
}
int CtxLr(lua_State* L) {
    lua_pushinteger(L, uint32_t(CheckContext(L)->ctx->lr));
    return 1;
}
int CtxCallOriginal(lua_State* L) {
    HookContext c = *CheckContext(L);
    InGameCode unlocked(c.mod, L);
    RunFrom(*c.hook, c.handler->older, *c.ctx, c.base);
    return 0;
}
int CtxCall(lua_State* L) {
    HookContext c = *CheckContext(L);
    uint32_t address = uint32_t(luaL_checkinteger(L, 2));
    auto function = g_functions.find(address);
    if (function == g_functions.end()) {
        char message[48];
        std::snprintf(message, sizeof message, "no game function at %08X", address);
        return luaL_error(L, "%s", message);
    }
    GuestFunc* host = function->second.host;
    InGameCode unlocked(c.mod, L);
    host(*c.ctx, c.base);
    return 0;
}

LuaMod* ModOf(lua_State* L) { return static_cast<LuaMod*>(lua_touserdata(L, lua_upvalueindex(1))); }
uint8_t* CheckAddress(lua_State* L) { return Host(uint32_t(luaL_checkinteger(L, 1))); }

int WLog(lua_State* L) {
    int n = lua_gettop(L);
    luaL_Buffer text;
    luaL_buffinit(L, &text);
    for (int i = 1; i <= n; i++) {
        if (i > 1) luaL_addchar(&text, ' ');
        luaL_tolstring(L, i, nullptr);
        luaL_addvalue(&text);
    }
    luaL_pushresult(&text);
    LogLine(ModOf(L)->info.name, lua_tostring(L, -1));
    return 0;
}
int ReadU8(lua_State* L) { return lua_pushinteger(L, uint8_t(safe_read8(CheckAddress(L)))), 1; }
int ReadU16(lua_State* L) { return lua_pushinteger(L, uint16_t(safe_read16(CheckAddress(L)))), 1; }
int ReadU32(lua_State* L) { return lua_pushinteger(L, safe_read32(CheckAddress(L))), 1; }
int ReadF32(lua_State* L) {
    uint32_t bits = safe_read32(CheckAddress(L));
    float value;
    memcpy(&value, &bits, 4);
    return lua_pushnumber(L, value), 1;
}
int WriteU8(lua_State* L) { return safe_write8(CheckAddress(L), uint32_t(luaL_checkinteger(L, 2))), 0; }
int WriteU16(lua_State* L) { return safe_write16(CheckAddress(L), uint32_t(luaL_checkinteger(L, 2))), 0; }
int WriteU32(lua_State* L) { return safe_write32(CheckAddress(L), uint32_t(luaL_checkinteger(L, 2))), 0; }
int WriteF32(lua_State* L) {
    uint8_t* at = CheckAddress(L);
    float value = float(luaL_checknumber(L, 2));
    uint32_t bits;
    memcpy(&bits, &value, 4);
    return safe_write32(at, bits), 0;
}

int CheckKey(lua_State* L) {
    int vk = 0;
    if (lua_type(L, 1) == LUA_TNUMBER) vk = int(lua_tointeger(L, 1));
    else vk = KeyFromName(luaL_checkstring(L, 1));
    if (vk <= 0 || vk > 255) luaL_error(L, "unknown key '%s'", lua_tostring(L, 1));
    return vk;
}
int KeyDown(lua_State* L) { return lua_pushboolean(L, g_down[CheckKey(L)]), 1; }
int KeyPressed(lua_State* L) {
    int vk = CheckKey(L);
    return lua_pushboolean(L, g_down[vk] && !g_was_down[vk]), 1;
}
int TakeKey(lua_State* L) {
    g_taken[CheckKey(L)] = lua_isnoneornil(L, 2) || lua_toboolean(L, 2);
    return 0;
}
int ForceKey(lua_State* L) {
    g_forced[CheckKey(L)] = lua_toboolean(L, 2) != 0;
    return 0;
}
int MouseLook(lua_State* L) {
    double x, y;
    {
        std::lock_guard<std::mutex> lock(g_look_mutex);
        x = std::exchange(g_look_x, 0.0);
        y = std::exchange(g_look_y, 0.0);
    }
    lua_pushnumber(L, x);
    lua_pushnumber(L, y);
    return 2;
}
// wml.setting(name, default): the value of mod.ini as the kind of thing the default is
int Setting(lua_State* L) {
    const char* name = luaL_checkstring(L, 1);
    const char* value = nullptr;
    for (auto& [key, text] : ModOf(L)->info.settings)
        if (key == name) value = text.c_str();
    lua_settop(L, 2);
    if (!value) return 1;
    if (lua_type(L, 2) == LUA_TBOOLEAN) {
        lua_pushboolean(L, !_stricmp(value, "true") || !_stricmp(value, "yes") || !_stricmp(value, "on") || !strcmp(value, "1"));
    } else if (lua_type(L, 2) == LUA_TNUMBER) {
        if (!lua_stringtonumber(L, value)) lua_pushvalue(L, 2);
    } else {
        lua_pushstring(L, value);
    }
    return 1;
}
int OnFrame(lua_State* L) {
    luaL_checktype(L, 1, LUA_TFUNCTION);
    lua_pushvalue(L, 1);
    int function = luaL_ref(L, LUA_REGISTRYINDEX);
    ModOf(L)->frame_callbacks.push_back(function);
    return 0;
}
int AddHook(lua_State* L) {
    LuaMod* mod = ModOf(L);
    uint32_t address = uint32_t(luaL_checkinteger(L, 1));
    luaL_checktype(L, 2, LUA_TFUNCTION);
    lua_pushvalue(L, 2);
    int function = luaL_ref(L, LUA_REGISTRYINDEX);
    char message[160] = "";
    {
        std::lock_guard<std::recursive_mutex> lock(g_hook_mutex);
        std::string why;
        if (Hook* hook = HookAt(address, why))
            hook->newest.store(new Handler{mod, function, hook->newest.load()}, std::memory_order_release);
        else
            std::snprintf(message, sizeof message, "could not hook %08X: %s", address, why.c_str());
    }
    if (!message[0]) return 0;
    luaL_unref(L, LUA_REGISTRYINDEX, function);
    return luaL_error(L, "%s", message);
}

void OpenWml(LuaMod* mod) {
    lua_State* L = mod->L;
    static const luaL_Reg context[] = {{"r", CtxR}, {"set_r", CtxSetR}, {"f", CtxF}, {"set_f", CtxSetF}, {"lr", CtxLr},
                                       {"call_original", CtxCallOriginal}, {"call", CtxCall}, {nullptr, nullptr}};
    luaL_newmetatable(L, kContextMeta);
    luaL_newlib(L, context);
    lua_setfield(L, -2, "__index");
    lua_pop(L, 1);

    static const luaL_Reg functions[] = {
        {"log", WLog}, {"read_u8", ReadU8}, {"read_u16", ReadU16}, {"read_u32", ReadU32}, {"read_f32", ReadF32},
        {"write_u8", WriteU8}, {"write_u16", WriteU16}, {"write_u32", WriteU32}, {"write_f32", WriteF32},
        {"key_down", KeyDown}, {"key_pressed", KeyPressed}, {"take_key", TakeKey}, {"force_key", ForceKey},
        {"mouse_look", MouseLook}, {"setting", Setting}, {"on_frame", OnFrame}, {"hook", AddHook}, {nullptr, nullptr}};
    std::string folder = Utf8(mod->info.folder.generic_wstring());
    lua_newtable(L);
    lua_pushlightuserdata(L, mod);
    luaL_setfuncs(L, functions, 1);
    lua_pushstring(L, mod->info.name.c_str());
    lua_setfield(L, -2, "mod_name");
    lua_pushstring(L, folder.c_str());
    lua_setfield(L, -2, "mod_folder");
    lua_pushstring(L, "SaintsRow-XEXRecomp");
    lua_setfield(L, -2, "host");
    lua_newtable(L);
    for (auto& [key, value] : mod->info.settings) {
        lua_pushstring(L, value.c_str());
        lua_setfield(L, -2, key.c_str());
    }
    lua_setfield(L, -2, "settings");
    lua_setglobal(L, "wml");

    lua_getglobal(L, "package");
    lua_pushstring(L, (folder + "/?.lua;" + folder + "/?/init.lua").c_str());
    lua_setfield(L, -2, "path");
    lua_pop(L, 1);
}

void StartMod(const ModInfo& info) {
    g_lua_mods.push_back(std::make_unique<LuaMod>());
    LuaMod* mod = g_lua_mods.back().get();
    mod->info = info;
    mod->L = luaL_newstate();
    if (!mod->L) return;
    lua_State* L = mod->L;
    luaL_openlibs(L);
    OpenWml(mod);
    Lock lock(mod);
    lua_pushcfunction(L, Traceback);
    std::string script = Utf8((info.folder / "main.lua").generic_wstring());
    if (luaL_loadfile(L, script.c_str()) != LUA_OK || lua_pcall(L, 0, 0, 1) != LUA_OK) ReportError(mod, L, "main.lua");
    else LogLine(info.name, "started");
    lua_settop(L, 0);
}

// ---------------------------------------------------------------- start and frames

// XamInputGetState(user, flags, state) and what mods hooked in front of it
Hook g_pad_hook;
void PadFromGame(GuestContext& ctx, uint8_t* base) {
    RunHook(g_pad_hook, ctx, base);
}
GuestFunc* g_real_pad = nullptr;
void RealPad(GuestContext& ctx, uint8_t* base) {
    uint32_t user = uint32_t(ctx.r[3]), state = uint32_t(ctx.r[5]);
    g_real_pad(ctx, base);
    if (user != 0 || !state) return;
    bool connected = uint32_t(ctx.r[3]) == 0;
    g_stick_x = connected ? int16_t(safe_read16(Host(state + 12))) : 0;
    g_stick_y = connected ? int16_t(safe_read16(Host(state + 14))) : 0;
}
bool HookPad(GuestContext& ctx) {
    int slot = ImportSlot("xam.xex", kPadOrdinal);
    if (slot < 0 || !ctx.imports) return false;
    auto* entry = const_cast<GuestFunc**>(&ctx.imports[slot]);
    g_real_pad = *entry;
    g_pad_hook.address = kPadThunk;
    g_pad_hook.original = RealPad;
    g_hook_at[kPadThunk] = &g_pad_hook;
    DWORD old;
    if (!VirtualProtect(entry, sizeof *entry, PAGE_READWRITE, &old)) return false;
    *entry = PadFromGame;
    return true;
}

// The menu's parts leave each other notes at a fixed address the game itself never uses. The port only has
// memory where the game asked for some, so ask for it as the game would.
void ReserveMailbox(GuestContext& ctx, uint8_t* base) {
    int slot = ImportSlot("xboxkrnl.exe", kAllocateOrdinal);
    if (slot >= 0) {
        GuestContext call = ctx;
        uint32_t arguments = (uint32_t(ctx.r[1]) - 0x400) & ~15u;
        Write32(arguments, kMailbox);
        Write32(arguments + 4, kMailboxSize);
        call.r[1] = arguments - 0x200;
        call.r[3] = arguments;
        call.r[4] = arguments + 4;
        call.r[5] = 0x3000;  // reserve and commit
        call.r[6] = 4;       // read and write
        call.r[7] = 0;
        call.imports[slot](call, base);
        if (uint32_t(call.r[3]) == 0 && Read32(arguments) == kMailbox) return;
        Log("the game could not give %08X (%08X), using memory of our own", kMailbox, uint32_t(call.r[3]));
    }
    g_private_mailbox.resize(kMailboxSize);
}

void OnFrameStart(GuestContext& ctx, uint8_t* base) {
    if (!g_started) {
        g_started = true;
        g_base = base;
        AddVectoredExceptionHandler(0, OnFault);
        ReserveMailbox(ctx, base);
        if (!HookPad(ctx)) Log("the controller can't be used in mods");
        ULONGLONG start = GetTickCount64();
        g_batch = true;
        for (auto& mod : g_mods) StartMod(mod);
        g_batch = false;
        MH_STATUS status = MH_ApplyQueued();
        Log("%zu mods started, %zu functions hooked (%s), %llu ms", g_lua_mods.size(), g_hook_at.size(),
            MH_StatusToString(status), GetTickCount64() - start);
        std::ofstream f(BuiltFile());
        f << DllMark() << "\n" << std::hex;
        for (uint32_t va : g_replaceable) f << va << "\n";
    }
    UpdateKeys();
    UpdateLook();
}

void OnFrameEnd() {
    for (auto& mod : g_lua_mods) {
        if (!mod->L) continue;
        Lock lock(mod.get());
        lua_State* L = mod->L;
        for (size_t i = 0; i < mod->frame_callbacks.size(); i++) {  // one may add more
            lua_pushcfunction(L, Traceback);
            lua_rawgeti(L, LUA_REGISTRYINDEX, mod->frame_callbacks[i]);
            if (lua_pcall(L, 0, 0, -2) != LUA_OK) ReportError(mod.get(), L, "on_frame");
            lua_pop(L, 1);
        }
    }
}

template <typename T>
T* Exported(HMODULE dll, const char* name) {
    return reinterpret_cast<T*>(reinterpret_cast<void*>(GetProcAddress(dll, name)));
}

void OnGameCode(HMODULE dll) {
    static bool done = false;
    if (std::exchange(done, true) || !g_code_usable) return;
    auto* mappings = Exported<const GuestMapping>(dll, "PPCFuncMappings");
    auto* exact = Exported<const uint8_t>(dll, "PPCExactCallees");
    auto* entry = Exported<const uint32_t>(dll, "PPCEntryPoint");
    auto* update = Exported<const char>(dll, "PPCUpdate");
    g_imports = Exported<const GuestImport>(dll, "PPCImports");
    if (!mappings || !exact || !entry || !update || !g_imports) {
        Log("OFF: this version of SaintsRow-XEXRecomp has other tables. The mods need an update.");
        return;
    }
    if (*entry != kEntryPoint || update[0]) {
        Log("OFF: the mods are made for the USA disc without a title update (entry %08X, update %s)", *entry,
            update[0] ? update : "none");
        return;
    }
    std::error_code ec, none;
    auto list_time = fs::last_write_time(CompilerDir() / "config" / "game.overrides", none);
    if (!none && fs::last_write_time(GameDll(), ec) < list_time) {
        Log("OFF: the game code was not compiled again. Close the game and start it once more.");
        return;
    }
    for (size_t i = 0; mappings[i].host; i++)
        g_functions[mappings[i].guest] = {mappings[i].host, mappings[i].body, exact[i] != 0};
    g_replaceable.insert(kStateFrame);  // the port replaces it itself
    std::string why;
    std::lock_guard<std::recursive_mutex> lock(g_hook_mutex);
    if (!HookAt(kStateFrame, why)) Log("OFF: no hook on the game's frame: %s", why.c_str());
    else Log("game code found, %zu functions", g_functions.size());
}

decltype(&LoadLibraryW) g_real_load = nullptr;
HMODULE WINAPI LoadLibraryHook(LPCWSTR name) {
    HMODULE dll = g_real_load(name);
    DWORD error = GetLastError();
    if (dll && name && !_wcsicmp(fs::path(name).filename().c_str(), L"SaintsRow.dll")) OnGameCode(dll);
    SetLastError(error);
    return dll;
}

void Init() {
    wchar_t self[MAX_PATH * 4];
    GetModuleFileNameW(nullptr, self, MAX_PATH * 4);
    fs::path exe = self;
    if (_wcsicmp(exe.filename().c_str(), L"SaintsRow.exe")) return;
    g_game_dir = exe.parent_path();
    g_mods_dir = g_game_dir / "mods";
    FindMods();
    if (g_mods.empty()) return;
    g_log = _wfopen((g_mods_dir / "wml.log").c_str(), L"w");
    Log("script mods for SaintsRow-XEXRecomp, version " HOST_VERSION);
    for (auto& mod : g_mods) Log("found %s", mod.name.c_str());
    PrepareOverrides();
    if (!g_code_usable) return;
    MH_STATUS status = MH_Initialize();
    if (status == MH_OK)
        status = MH_CreateHook(reinterpret_cast<void*>(LoadLibraryW), reinterpret_cast<void*>(LoadLibraryHook),
                               reinterpret_cast<void**>(&g_real_load));
    if (status == MH_OK)
        status = MH_CreateHook(reinterpret_cast<void*>(GetAsyncKeyState), reinterpret_cast<void*>(KeyStateForGame),
                               reinterpret_cast<void**>(&g_real_key_state));
    if (status == MH_OK) status = MH_EnableHook(MH_ALL_HOOKS);
    if (status != MH_OK) Log("OFF: could not hook Windows' functions: %s", MH_StatusToString(status));
}

}  // namespace

// ---------------------------------------------------------------- files for Lua
extern "C" {
FILE* utf8_fopen(const char* name, const char* mode) { return _wfopen(Wide(name).c_str(), Wide(mode).c_str()); }
FILE* utf8_freopen(const char* name, const char* mode, FILE* file) {
    return name ? _wfreopen(Wide(name).c_str(), Wide(mode).c_str(), file) : freopen(nullptr, mode, file);
}
int utf8_remove(const char* name) { return _wremove(Wide(name).c_str()); }
int utf8_rename(const char* from, const char* to) { return _wrename(Wide(from).c_str(), Wide(to).c_str()); }

// ---------------------------------------------------------------- winmm.dll
extern const char* const winmm_names[];  // winmm_exports.S, made by build.sh
extern void* winmm_pointers[];

UINT WINAPI Proxy_timeBeginPeriod(UINT period) {
    static std::once_flag once;
    std::call_once(once, Init);
    for (int i = 0; winmm_names[i]; i++)
        if (!strcmp(winmm_names[i], "timeBeginPeriod") && winmm_pointers[i])
            return reinterpret_cast<UINT(WINAPI*)(UINT)>(winmm_pointers[i])(period);
    return 0;
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID) {
    if (reason != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(self);
    wchar_t path[MAX_PATH];
    UINT n = GetSystemDirectoryW(path, MAX_PATH);
    if (!n || n > MAX_PATH - 12) return FALSE;
    wcscat(path, L"\\winmm.dll");
    HMODULE windows = LoadLibraryW(path);
    if (windows && windows != self)
        for (int i = 0; winmm_names[i]; i++)
            winmm_pointers[i] = reinterpret_cast<void*>(GetProcAddress(windows, winmm_names[i]));
    return TRUE;
}
}
