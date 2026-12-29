# Phone / MP3 playback fallback

music_player.dll is a WML native module built from music_player.c. It detects the stub XMP backend in rexruntime.dll and supplies Windows MCI audio decoding while retaining native playlist handles/notifications. It does not replace the runtime DLL or change radio playback. Existing capable runtimes are left alone. Errors are logged as music fallback messages in mods/wml.log. Files must exist under the local game directory; foreign absolute paths and parent traversal are rejected.

Build with SaintsReborn clang-cl using its VC/Windows SDK include and lib directories, --no-default-config /LD /O2 /W4 /WX /clang:-fuse-ld=lld /I modding/include music_player.c /link /OUT:music_player.dll winmm.lib.

Verified using actual muted MP3 playback, pause/resume, state query, stop and playlist release in a host API harness. Live phone controls and transition timing remain to be checked in game.
