/* Lua's file functions take UTF-8 names here, so a mod folder may have any letters in its path. */
#pragma once
#include <stdio.h>
#include <stdlib.h>
#ifdef __cplusplus
extern "C" {
#endif
FILE* utf8_fopen(const char* name, const char* mode);
FILE* utf8_freopen(const char* name, const char* mode, FILE* file);
int utf8_remove(const char* name);
int utf8_rename(const char* from, const char* to);
#ifdef __cplusplus
}
#else
#define fopen utf8_fopen
#define freopen utf8_freopen
#define remove utf8_remove
#define rename utf8_rename
#endif
