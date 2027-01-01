/* paw_army41.dll: raises the campaign's limit of units in a land army from 20 to LIMIT below (Rome II 2.4.0, Empire.Retail.dll of 28,708,352 bytes).
   It changes one number in the game's memory and nothing else: no hooks, no threads, no network, no files.
   The number is in Empire.Retail.dll + 0x19A0C90 (land; + 0x19A0C94 is ships, not touched). The game saves it with the campaign.
   It writes only if the two functions that read the numbers are byte for byte the known ones and point to that place, and the number is 20. */
#include <windows.h>
#include <string.h>
typedef unsigned int u32;
#define LIMIT 41                    /* the new limit: the only place it is set */
#define AS_TEXT_(x) #x
#define AS_TEXT(x) AS_TEXT_(x)
#define LAND 0x19A0C90u
#define SEA  0x19A0C94u
#define GET_LAND 0x77FB90u          /* mov eax,[land]; ret */
#define GET_SEA  0x77FBA0u          /* mov eax,[sea]; ret */
#define PUSHSTRING 0xF4B2F0u
static const unsigned char PUSH[24] = { 0x55,0x8b,0x6c,0x24,0x0c,0x85,0xed,0x75,0x10,0x8b,0x4c,0x24,0x08,0x8b,0x41,0x08,0x89,0x68,0x04,0x83,0x41,0x08,0x08,0x5d };
typedef void (__cdecl *pushstring_t)(void *L, const char *s);

#ifdef TEST
static unsigned char *fake;
static pushstring_t test_push;
static u32 base(void) { return (u32)fake; }
#else
static u32 base(void) { return (u32)GetModuleHandleA("empire.retail.dll"); }
#endif

static int reader(u32 at, u32 value)
{
    const unsigned char *p = (const unsigned char *)at;
    return p[0] == 0xA1 && *(const u32 *)(p + 1) == value && p[5] == 0xC3;
}

static const char *raise_limit(u32 b)
{
    volatile u32 *land = (volatile u32 *)(b + LAND), *sea = (volatile u32 *)(b + SEA);
    if (!reader(b + GET_LAND, b + LAND) || !reader(b + GET_SEA, b + SEA)) return "wrong game build";
    if (*land == LIMIT) return "already " AS_TEXT(LIMIT);
    if (*land != 20 || *sea < 1 || *sea > 100) return "not 20, left alone";
    *land = LIMIT;
    return *land == LIMIT ? "set to " AS_TEXT(LIMIT) : "not set";
}

__declspec(dllexport) int __cdecl paw_army41(void *L)
{
    const char *r; u32 b = base();
    __try {
        if (!b || memcmp((const void *)(b + PUSHSTRING), PUSH, sizeof PUSH)) return 0;      /* unknown build: Lua gets nothing back */
        r = raise_limit(b);
    } __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
#ifdef TEST
    test_push(L, r);
#else
    ((pushstring_t)(b + PUSHSTRING))(L, r);
#endif
    return 1;
}

#ifdef TEST
#include "test_part.h"
#endif
BOOL WINAPI DllMain(HINSTANCE h, DWORD why, LPVOID x) { (void)x; if (why == DLL_PROCESS_ATTACH) DisableThreadLibraryCalls(h); return TRUE; }
