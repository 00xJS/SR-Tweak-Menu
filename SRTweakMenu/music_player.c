/* SR Tweak Menu - MP3 player audio for runtimes whose XMP player is a stub.
 *
 * The runtime's XMP player (rexruntime.dll, built 2026-10-19) accepts the
 * game's playlists and says "playing" but decodes nothing. The game's own
 * music logic is kept as it is - it picks the song, builds a one-song
 * playlist (0x826595E0) and plays it (0x82659248), pauses, resumes, stops
 * and moves on (0x82217118) - and features.lua watches those calls with Lua
 * hooks and writes what to do into a mailbox in guest memory. This DLL reads
 * the mailbox every frame and plays the song with Windows MCI. When a song
 * reaches its end it reports "stopped", and features.lua runs the game's
 * next track, so playlists, shuffle and repeat stay the game's.
 *
 * Mailbox at guest 0x00F03000 (the loader's zero-filled low region, next to
 * menu_overlay.c's), big-endian words:
 *   +0x00 u32 magic 'SRMP' (written here)     +0x04 u32 heartbeat (here)
 *   +0x08 u32 command seq (Lua bumps it)      +0x0C u32 command: 1 play, 2 pause, 3 resume, 4 stop
 *   +0x10 f32 volume 0..1 (Lua, any time)     +0x14 u32 state (here): 0 stopped, 1 playing, 2 paused
 *   +0x18 u32 songs ended (here, counts up)   +0x1C u32 last error (here, MCI code)
 *   +0x40 ..  path of the song to play, UTF-8, relative to the game folder (data/audio/...)
 *
 * It also plays the Locked Cars sounds from gta_sfx in the mod's folder (car_audio.lua), whether or not
 * the runtime plays its own music: +0x4FC u32 'SFX1' (written here), and at +0x500, 64 bytes a channel:
 *   +0 u32 seq (Lua bumps it)   +4 u32 command: 1 play, 2 play looping, 3 stop, 4 volume only
 *   +8 f32 volume 0..1          +12 the file's name          +60 f32 pan, -1 all left to 1 all right
 *
 * The Inner Circle phone's sounds have a slot of the same shape at +0x680, ready when +0x4F8 says 'PHN1' (written
 * here). Command 1 plays, 3 stops, and a new sound replaces the last, as from one small speaker. An MCI play holds
 * the frame up for about 45 ms, too long for a key press, so a thread of its own plays these through waveOut.
 *
 * Bullet Time's slowed sound: +0x20 f32 sound speed (Lua; 1 normal, 0 leave it), +0x24 u32 'SPD1' (here, once the
 * runtime's audio driver is found and checked), +0x28 f32 the speed in effect (here). The game mixes its own sound
 * and the runtime (rexruntime.dll) plays it through an SDL3 audio stream at SDLAudioDriver+0x18; the stream's
 * frequency ratio (SDL_SetAudioStreamFrequencyRatio, inside the runtime at RVA 0x598B80, field +0x58) slows and
 * pitches down everything the game plays, and the stream then pulls the game's audio more slowly. The driver is
 * found by swapping its SubmitFrame slot in the vtable (RVA 0x71F4F8, slot 1, RVA 0x12A590), an 8-byte write.
 * Every byte is checked first; anything different and nothing is touched. MCI music and car sounds aren't slowed.
 *
 * Build with the Saints Reborn toolchain (clang-cl + winsysroot): /LD music_player.c winmm.lib
 */
#define WIN32_LEAN_AND_MEAN
#define UNICODE
#include <windows.h>
#include <mmsystem.h>
#include <digitalv.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>
#include "wml.h"

#define BOX 0x00F03000u
#define MAGIC 0x53524D50u /* 'SRMP' */
#define PATH_AT 0x40u
#define PATH_MAX_BYTES 1024u
#define SFX_READY_AT 0x4FCu
#define SFX_READY 0x53465831u /* 'SFX1' */
#define SFX_AT 0x500u
#define SFX_SIZE 64u
#define SFX_CHANNELS 6
#define PHONE_READY_AT 0x4F8u
#define PHONE_READY 0x50484E31u /* 'PHN1' */
#define PHONE_AT (SFX_AT + SFX_CHANNELS * SFX_SIZE)

static const WmlApi *A;
static const WmlMod *M;
static wchar_t root[1024];
static MCIDEVICEID device;
static uint32_t state, ended, last_seq, heartbeat;
static float volume = -1.f;
static int music_on;
static wchar_t sfx_root[1024];
static uint32_t sfx_seq[SFX_CHANNELS], sfx_frames;
static char sfx_name[SFX_CHANNELS][48];

static void report(MCIERROR err, const char *what) {
  char text[200];
  snprintf(text, sizeof text, "music: %s failed (MCI %lu)", what, (unsigned long)err);
  A->log(M, text);
  A->write_u32(BOX + 0x1C, (uint32_t)err);
}
static void close_audio(void) {
  if (device) { mciSendCommandW(device, MCI_CLOSE, MCI_WAIT, 0); device = 0; }
  state = 0;
}
static void apply_volume(void) {
  if (!device || volume < 0) return;
  MCI_DGV_SETAUDIO_PARMS p = {0};
  p.dwItem = MCI_DGV_SETAUDIO_VOLUME;
  p.dwValue = (DWORD)(volume * 1000.f);
  mciSendCommandW(device, MCI_SETAUDIO, MCI_DGV_SETAUDIO_ITEM | MCI_DGV_SETAUDIO_VALUE, (DWORD_PTR)&p);
}
static int box_ok(void) {
  void *host = A->guest_pointer(BOX);
  MEMORY_BASIC_INFORMATION info;
  if (!host || !VirtualQuery(host, &info, sizeof info) || info.State != MEM_COMMIT) return 0;
  if (!(info.Protect & (PAGE_READWRITE | PAGE_EXECUTE_READWRITE))) return 0;
  return (uintptr_t)info.BaseAddress + info.RegionSize >= (uintptr_t)host + PHONE_AT + SFX_SIZE;
}
static void play_path(void) {
  char utf8[PATH_MAX_BYTES + 1];
  memcpy(utf8, A->guest_pointer(BOX + PATH_AT), PATH_MAX_BYTES);
  utf8[PATH_MAX_BYTES] = 0;
  close_audio();
  wchar_t rel[PATH_MAX_BYTES + 1], full[2048];
  if (!utf8[0] || strstr(utf8, "..") || strchr(utf8, ':')) { A->log(M, "music: bad song path"); return; }
  if (!MultiByteToWideChar(CP_UTF8, 0, utf8, -1, rel, PATH_MAX_BYTES + 1)) return;
  for (wchar_t *c = rel; *c; c++) if (*c == L'/') *c = L'\\';
  swprintf(full, 2048, L"%ls\\%ls", root, rel);
  if (GetFileAttributesW(full) == INVALID_FILE_ATTRIBUTES) {
    char t[1200]; snprintf(t, sizeof t, "music: song not found: %s", utf8); A->log(M, t); return;
  }
  MCI_OPEN_PARMSW open = {0};
  open.lpstrDeviceType = L"mpegvideo";
  open.lpstrElementName = full;
  MCIERROR e = mciSendCommandW(0, MCI_OPEN, MCI_OPEN_TYPE | MCI_OPEN_ELEMENT | MCI_WAIT, (DWORD_PTR)&open);
  if (e) { report(e, "open"); return; }
  device = open.wDeviceID;
  apply_volume();
  MCI_PLAY_PARMS run = {0};
  e = mciSendCommandW(device, MCI_PLAY, 0, (DWORD_PTR)&run);
  if (e) { report(e, "play"); close_audio(); return; }
  state = 1;
  char t[1200]; snprintf(t, sizeof t, "music: playing %s", utf8); A->log(M, t);
}
static void music_frame(void) {
  heartbeat++;
  A->write_u32(BOX + 0x04, heartbeat);
  if ((heartbeat & 63) == 0 && A->read_u32(BOX) != MAGIC) A->write_u32(BOX, MAGIC);
  float v = A->read_f32(BOX + 0x10);
  if (v >= 0.f && v <= 1.f && v != volume) { volume = v; apply_volume(); }
  uint32_t seq = A->read_u32(BOX + 0x08);
  if (seq != last_seq) {
    last_seq = seq;
    uint32_t cmd = A->read_u32(BOX + 0x0C);
    if (cmd == 1) play_path();
    else if (cmd == 2 && device && state == 1) { MCI_GENERIC_PARMS p = {0}; if (!mciSendCommandW(device, MCI_PAUSE, 0, (DWORD_PTR)&p)) state = 2; }
    else if (cmd == 3 && device && state == 2) { MCI_PLAY_PARMS p = {0}; if (!mciSendCommandW(device, MCI_RESUME, 0, (DWORD_PTR)&p)) state = 1; }
    else if (cmd == 4) close_audio();
  }
  /* The end of a song: MCI's mode goes to "stopped" while we think it plays. */
  if (device && state == 1 && (heartbeat & 15) == 0) {
    MCI_STATUS_PARMS p = {0};
    p.dwItem = MCI_STATUS_MODE;
    if (!mciSendCommandW(device, MCI_STATUS, MCI_STATUS_ITEM, (DWORD_PTR)&p) && p.dwReturn == MCI_MODE_STOP) {
      close_audio();
      ended++;
      A->write_u32(BOX + 0x18, ended);
      A->log(M, "music: song ended");
    }
  }
  A->write_u32(BOX + 0x14, state);
}
static void sfx_send(int ch, const wchar_t *verb, const wchar_t *rest) {
  wchar_t cmd[1400];
  swprintf(cmd, 1400, L"%ls srtsfx%d %ls", verb, ch, rest);
  MCIERROR e = mciSendStringW(cmd, NULL, 0, NULL);
  if (e) {
    char t[160];
    snprintf(t, sizeof t, "sfx: channel %d: %ls failed (MCI %lu)", ch, verb, (unsigned long)e);
    A->log(M, t);
  }
}
/* "volume to" sets both ears; "left volume to" and "right volume to" set one each (0..1000, checked
 * with status: left 300 and right 900 read back as volume 600). The far ear keeps a quarter. */
static void sfx_volume(int ch, float v, float pan) {
  wchar_t rest[64];
  if (!(v >= 0.f)) v = 0.f;
  if (v > 1.f) v = 1.f;
  if (!(pan >= -1.f && pan <= 1.f)) pan = 0.f;
  if (pan > -0.01f && pan < 0.01f) {
    swprintf(rest, 64, L"volume to %d", (int)(v * 1000.f));
    sfx_send(ch, L"setaudio", rest);
    return;
  }
  float left = pan > 0.f ? 1.f - 0.75f * pan : 1.f;
  float right = pan < 0.f ? 1.f + 0.75f * pan : 1.f;
  swprintf(rest, 64, L"left volume to %d", (int)(v * left * 1000.f));
  sfx_send(ch, L"setaudio", rest);
  swprintf(rest, 64, L"right volume to %d", (int)(v * right * 1000.f));
  sfx_send(ch, L"setaudio", rest);
}
/* A file's name stays open on its channel, so playing it again is quick. */
static int sfx_open(int ch, const char *name) {
  if (!strcmp(name, sfx_name[ch])) return 1;
  for (const char *c = name; *c; c++) {
    if (!((*c >= 'a' && *c <= 'z') || (*c >= '0' && *c <= '9') || *c == '_' || *c == '.')) { A->log(M, "sfx: bad file name"); return 0; }
  }
  if (sfx_name[ch][0]) sfx_send(ch, L"close", L"");
  sfx_name[ch][0] = 0;
  wchar_t full[1200], cmd[1400];
  swprintf(full, 1200, L"%ls\\%hs", sfx_root, name);
  swprintf(cmd, 1400, L"open \"%ls\" type mpegvideo alias srtsfx%d", full, ch);
  MCIERROR e = mciSendStringW(cmd, NULL, 0, NULL);
  if (e) {
    char t[200];
    snprintf(t, sizeof t, "sfx: can't open %s (MCI %lu)", name, (unsigned long)e);
    A->log(M, t);
    return 0;
  }
  strcpy(sfx_name[ch], name);
  return 1;
}
static void sfx_step(void) {
  if ((++sfx_frames & 63) == 1) A->write_u32(BOX + SFX_READY_AT, SFX_READY);
  for (int ch = 0; ch < SFX_CHANNELS; ch++) {
    uint32_t base = BOX + SFX_AT + ch * SFX_SIZE;
    uint32_t seq = A->read_u32(base);
    if (seq == sfx_seq[ch]) continue;
    sfx_seq[ch] = seq;
    uint32_t cmd = A->read_u32(base + 4);
    float v = A->read_f32(base + 8), pan = A->read_f32(base + 60);
    if (cmd == 1 || cmd == 2) {
      char name[48];
      memcpy(name, A->guest_pointer(base + 12), 47);
      name[47] = 0;
      if (!sfx_open(ch, name)) continue;
      sfx_volume(ch, v, pan);
      if (cmd == 1) sfx_send(ch, L"play", L"from 0");
      else { sfx_send(ch, L"seek", L"to start"); sfx_send(ch, L"play", L"repeat"); }
    } else if (cmd == 3 && sfx_name[ch][0]) {
      sfx_send(ch, L"stop", L"");
    } else if (cmd == 4 && sfx_name[ch][0]) {
      sfx_volume(ch, v, pan);
    }
  }
}
/* ---- The phone's sounds (see the top) ---- */
#define PHONE_BYTES (4u * 64000u)
static HANDLE phone_wake;
static CRITICAL_SECTION phone_lock;
static char phone_name[48]; /* empty: stop. Both under the lock. */
static float phone_volume;
static uint32_t phone_seq;

/* The samples of one of ours (16-bit mono, 32000 a second, a 44-byte header) at a volume. Returns bytes. */
static DWORD phone_load(const char *name, float v, short *out) {
  wchar_t full[1200];
  unsigned char head[44];
  DWORD got = 0, size;
  swprintf(full, 1200, L"%ls\\%hs", sfx_root, name);
  HANDLE f = CreateFileW(full, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
  if (f == INVALID_HANDLE_VALUE) return 0;
  if (!ReadFile(f, head, 44, &got, NULL) || got != 44 || memcmp(head, "RIFF", 4) || memcmp(head + 8, "WAVEfmt ", 8) ||
      memcmp(head + 36, "data", 4) || *(uint16_t *)(head + 20) != 1 || *(uint16_t *)(head + 22) != 1 ||
      *(uint32_t *)(head + 24) != 32000 || *(uint16_t *)(head + 34) != 16) { CloseHandle(f); return 0; }
  size = *(uint32_t *)(head + 40);
  if (size > PHONE_BYTES) size = PHONE_BYTES;
  if (!ReadFile(f, out, size, &got, NULL)) got = 0;
  CloseHandle(f);
  got &= ~1u;
  for (DWORD i = 0; i < got / 2; i++) out[i] = (short)(out[i] * v);
  return got;
}
static DWORD WINAPI phone_thread(void *unused) {
  static short samples[PHONE_BYTES / 2];
  WAVEFORMATEX format = {WAVE_FORMAT_PCM, 1, 32000, 64000, 2, 16, 0};
  HWAVEOUT out = NULL;
  WAVEHDR block = {0};
  (void)unused;
  for (;;) {
    /* Five quiet seconds let go of the device, so the next sound finds the headphones that were plugged in. */
    DWORD woke = WaitForSingleObject(phone_wake, out ? 5000 : INFINITE);
    if (woke != WAIT_OBJECT_0 && woke != WAIT_TIMEOUT) return 0;
    if (out) {
      waveOutReset(out);
      if (block.dwFlags & WHDR_PREPARED) waveOutUnprepareHeader(out, &block, sizeof block);
    }
    memset(&block, 0, sizeof block);
    if (woke == WAIT_TIMEOUT) { waveOutClose(out); out = NULL; continue; }
    char name[48];
    float v;
    EnterCriticalSection(&phone_lock);
    memcpy(name, phone_name, 48);
    v = phone_volume;
    LeaveCriticalSection(&phone_lock);
    if (!name[0]) continue;
    DWORD size = phone_load(name, v, samples);
    if (!size) continue;
    for (int attempt = 0; attempt < 2; attempt++) {
      if (!out && waveOutOpen(&out, WAVE_MAPPER, &format, 0, 0, CALLBACK_NULL)) { out = NULL; break; }
      memset(&block, 0, sizeof block);
      block.lpData = (LPSTR)samples;
      block.dwBufferLength = size;
      if (!waveOutPrepareHeader(out, &block, sizeof block) && !waveOutWrite(out, &block, sizeof block)) break;
      if (block.dwFlags & WHDR_PREPARED) waveOutUnprepareHeader(out, &block, sizeof block);
      memset(&block, 0, sizeof block);
      waveOutClose(out); /* the device went away: once more with whatever is there now */
      out = NULL;
    }
  }
}
static void phone_setup(void) {
  InitializeCriticalSection(&phone_lock);
  phone_wake = CreateEventW(NULL, FALSE, FALSE, NULL);
  HANDLE thread = phone_wake ? CreateThread(NULL, 0, phone_thread, NULL, 0, NULL) : NULL;
  if (!thread) { phone_wake = NULL; A->log(M, "phone: no thread for its sounds; the game's own are used"); return; }
  CloseHandle(thread);
  A->write_u32(BOX + PHONE_AT, 0);
  A->write_u32(BOX + PHONE_READY_AT, PHONE_READY);
}
static void phone_step(void) {
  if (!phone_wake) return;
  if ((sfx_frames & 63) == 1) A->write_u32(BOX + PHONE_READY_AT, PHONE_READY);
  uint32_t seq = A->read_u32(BOX + PHONE_AT);
  if (seq == phone_seq) return;
  phone_seq = seq;
  uint32_t cmd = A->read_u32(BOX + PHONE_AT + 4);
  float v = A->read_f32(BOX + PHONE_AT + 8);
  char name[48] = {0};
  if (cmd == 1) {
    memcpy(name, A->guest_pointer(BOX + PHONE_AT + 12), 47);
    for (const char *c = name; *c; c++) {
      if (!((*c >= 'a' && *c <= 'z') || (*c >= '0' && *c <= '9') || *c == '_' || *c == '.')) { A->log(M, "phone: bad file name"); return; }
    }
  } else if (cmd != 3) return;
  if (!(v >= 0.f)) v = 0.f;
  if (v > 1.f) v = 1.f;
  EnterCriticalSection(&phone_lock);
  memcpy(phone_name, name, 48);
  phone_volume = v;
  LeaveCriticalSection(&phone_lock);
  SetEvent(phone_wake);
}
/* ---- Bullet Time: slow the game's sound (see the top) ---- */
#define SPEED_AT 0x20u
#define SPEED_READY 0x53504431u /* 'SPD1' */
typedef void (*SubmitFn)(void *self, uint32_t frame);
typedef unsigned char (*RatioFn)(void *stream, float ratio);
static SubmitFn submit_original;
static RatioFn set_ratio;
static void *volatile driver;
static float speed_now = 1.f;
static void submit_hook(void *self, uint32_t frame) {
  driver = self;
  submit_original(self, frame);
}
static void speed_setup(HMODULE runtime, size_t size) {
  unsigned char *base = (unsigned char *)runtime;
  if (size < 0x720000) return;
  void **slot = (void **)(base + 0x71F4F8 + 8);
  unsigned char *submit = base + 0x12A590, *ratio = base + 0x598B80;
  if (*slot != (void *)submit) { A->log(M, "sound speed: unknown runtime (driver), off"); return; }
  /* SDL_SetAudioStreamFrequencyRatio: null check, 0.01..100 range, lock, store at +0x58, unlock */
  static const unsigned char head[] = {0x56, 0x48, 0x83, 0xEC, 0x30, 0x0F, 0x29, 0x74, 0x24, 0x20, 0x48, 0x85, 0xC9};
  static const unsigned char store[] = {0xF3, 0x0F, 0x11, 0x76, 0x58};
  if (memcmp(ratio, head, sizeof head) || memcmp(ratio + 0x62, store, sizeof store)) {
    A->log(M, "sound speed: unknown runtime (stream), off"); return;
  }
  set_ratio = (RatioFn)ratio;
  submit_original = (SubmitFn)submit;
  DWORD old;
  if (!VirtualProtect(slot, sizeof(void *), PAGE_READWRITE, &old)) return;
  InterlockedExchangePointer(slot, (void *)submit_hook);
  VirtualProtect(slot, sizeof(void *), old, &old);
  A->write_f32(BOX + SPEED_AT, 0.f);
  A->write_f32(BOX + SPEED_AT + 8, 1.f);
  A->write_u32(BOX + SPEED_AT + 4, SPEED_READY);
  A->log(M, "sound speed: ready");
}
/* Split ReX. Only the APU's imported SDL submit call passes here. Never retain
 * a stream across submissions or touch guest memory from the audio thread. */
typedef unsigned char (*PutFn)(void *,const void *,int);
typedef float (*GetRatioFn)(void *);
static PutFn apu_put;
static GetRatioFn apu_get;
static RatioFn apu_set;
static volatile LONG requested=1000, applied=1000, last_frame_ms;
static int split_ready, split_done;
static unsigned char submit_audio(void *stream,const void *data,int bytes) {
  LONG rate=InterlockedCompareExchange(&requested,0,0);
  DWORD stamp=(DWORD)InterlockedCompareExchange(&last_frame_ms,0,0);
  if (GetTickCount()-stamp>1500) rate=1000;
  if (stream && (rate!=1000 || applied!=1000)) {
    float before=apu_get(stream);
    LONG actual=(LONG)(before*1000.f+.5f);
    /* Respect another owner, including a later adjustment by the game. */
    if (actual==1000 || actual==applied) {
      if (actual==rate || apu_set(stream,rate*.001f)) InterlockedExchange(&applied,rate);
      else InterlockedExchange(&applied,-1);
    }
  }
  return apu_put(stream,data,bytes);
}
static void **apu_slot(HMODULE module,PutFn original) {
  BYTE *base=(BYTE*)module;
  IMAGE_NT_HEADERS *nt=(IMAGE_NT_HEADERS*)(base+((IMAGE_DOS_HEADER*)base)->e_lfanew);
  IMAGE_DATA_DIRECTORY imports=nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  if (!imports.VirtualAddress) return NULL;
  IMAGE_IMPORT_DESCRIPTOR *desc=(IMAGE_IMPORT_DESCRIPTOR*)(base+imports.VirtualAddress);
  for (size_t i=0;i<imports.Size/sizeof(*desc) && desc[i].Name;i++) {
    if (_stricmp((char*)base+desc[i].Name,"SDL3.dll")) continue;
    void **entry=(void**)(base+desc[i].FirstThunk);
    for (;*entry;entry++) if (*entry==(void*)original) return entry;
  }
  return NULL;
}
static void split_setup(void) {
  HMODULE module=GetModuleHandleW(L"rexapu-sdl3.dll");
  if (!module) return;
  split_done=1;
  HMODULE sdl=GetModuleHandleW(L"SDL3.dll");
  if (!sdl) return;
  apu_put=(PutFn)GetProcAddress(sdl,"SDL_PutAudioStreamData");
  apu_get=(GetRatioFn)GetProcAddress(sdl,"SDL_GetAudioStreamFrequencyRatio");
  apu_set=(RatioFn)GetProcAddress(sdl,"SDL_SetAudioStreamFrequencyRatio");
  void **slot=apu_put && apu_get && apu_set ? apu_slot(module,apu_put) : NULL;
  DWORD old;
  if (!slot || !VirtualProtect(slot,sizeof(*slot),PAGE_READWRITE,&old)) {
    A->log(M,"sound speed: SDL stream unavailable or already claimed");return;
  }
  void *was=InterlockedCompareExchangePointer(slot,(void*)submit_audio,(void*)apu_put);
  VirtualProtect(slot,sizeof(*slot),old,&old);
  if (was!=(void*)apu_put) return;
  split_ready=1;
  A->write_f32(BOX+SPEED_AT,1.f);
  A->write_f32(BOX+SPEED_AT+8,1.f);
  A->write_u32(BOX+SPEED_AT+4,SPEED_READY);
  A->log(M,"sound speed: split SDL3 ready");
}
static void split_step(void) {
  static LONG reported=1000;
  static int told;
  float v=A->read_f32(BOX+SPEED_AT);
  if (!(v>=.4f && v<=1.f)) v=1.f;
  InterlockedExchange(&last_frame_ms,(LONG)GetTickCount());
  InterlockedExchange(&requested,(LONG)(v*1000.f+.5f));
  LONG now=InterlockedCompareExchange(&applied,0,0);
  if (now!=reported) {
    reported=now;
    if (now<0) { A->log(M,"sound speed: SDL rejected ratio");return; }
    A->write_f32(BOX+SPEED_AT+8,now*.001f);
    if (!told && now<1000) { told=1;A->log(M,"sound speed: SDL3 slowdown applied"); }
  }
}

static void speed_step(void) {
  if (!split_done && !set_ratio && (sfx_frames==1 || !(sfx_frames%120))) split_setup();
  if (split_ready) { split_step(); return; }
  if (!set_ratio || !driver) return;
  float want = A->read_f32(BOX + SPEED_AT);
  if (want == 0.f) want = 1.f;
  if (!(want >= 0.25f && want <= 1.5f)) return;
  if (want > speed_now - 0.002f && want < speed_now + 0.002f && want != 1.f) return;
  if (want == speed_now) return;
  void *stream = *(void **)((char *)driver + 0x18);
  if (!stream) return;
  static int told;
  if (set_ratio(stream, want)) {
    speed_now = want;
    A->write_f32(BOX + SPEED_AT + 8, want);
    if (!told) { told = 1; A->log(M, "sound speed: driver found, first change applied"); }
  }
}
static void on_frame(void *user) {
  (void)user;
  if (music_on) music_frame();
  sfx_step();
  phone_step();
  speed_step();
}
static int contains(const unsigned char *p, size_t size, const char *needle) {
  size_t n = strlen(needle);
  for (size_t i = 0; i + n <= size; i++) if (!memcmp(p + i, needle, n)) return 1;
  return 0;
}
WML_EXPORT int wml_mod_init(const WmlApi *api, const WmlMod *mod) {
  if (!api || api->version != WML_API_VERSION || api->size < sizeof(WmlApi)) return 1;
  A = api; M = mod;
  HMODULE runtime = GetModuleHandleW(L"rexruntime.dll");
  size_t size = 0;
  music_on = 0;
  if (runtime) {
  IMAGE_DOS_HEADER *dos = (IMAGE_DOS_HEADER *)runtime;
  IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)((char *)runtime + dos->e_lfanew);
  size = nt->OptionalHeader.SizeOfImage;
  music_on = contains((unsigned char *)runtime, size, "Playlist playback not supported");
  /* From 2026-12-20 saintsrow.exe plays the playlists itself, also through MCI. Two players on one file
   * is MCI error 265 for the second one, on every song. */
  if (music_on) {
    HMODULE game = GetModuleHandleW(NULL);
    IMAGE_NT_HEADERS *gh = (IMAGE_NT_HEADERS *)((char *)game + ((IMAGE_DOS_HEADER *)game)->e_lfanew);
    IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(gh);
    for (int i = 0; i < gh->FileHeader.NumberOfSections && music_on; i++)
      if (!memcmp(sec[i].Name, ".rdata", 6) && contains((unsigned char *)game + sec[i].VirtualAddress, sec[i].Misc.VirtualSize, "ended; next song")) music_on = 0;
  }
  }
  if (!music_on) A->log(M, "music: native playlist, independent car and phone sounds");
  if (!box_ok()) { A->log(M, "music: mailbox memory not available"); return 0; }
  wchar_t folder[1024], relative[1200];
  if (!MultiByteToWideChar(CP_UTF8, 0, mod->folder, -1, folder, 1024)) return 1;
  swprintf(relative, 1200, L"%ls\\..\\..\\game", folder);
  if (!GetFullPathNameW(relative, 1024, root, NULL)) return 1;
  swprintf(sfx_root, 1024, L"%ls\\gta_sfx", folder);
  for (int ch = 0; ch < SFX_CHANNELS; ch++) {
    A->write_u32(BOX + SFX_AT + ch * SFX_SIZE, 0);
    A->write_u32(BOX + SFX_AT + ch * SFX_SIZE + 60, 0);
  }
  A->write_u32(BOX + SFX_READY_AT, SFX_READY);
  phone_setup();
  if (phone_wake) A->log(M, "phone: custom sound worker ready");
  split_setup();
  if (!split_done && runtime) speed_setup(runtime, size);
  if (music_on) {
    A->write_u32(BOX + 0x08, 0);
    A->write_u32(BOX + 0x14, 0);
    A->write_u32(BOX, MAGIC);
    A->log(M, "music: Windows MP3 player ready for the stub XMP runtime");
  }
  A->on_frame(on_frame, 0);
  return 0;
}

