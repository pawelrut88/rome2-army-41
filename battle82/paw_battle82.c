/* paw_battle82.dll: for the mod "82 v 82 battles" (Rome II 2.4.0, Empire.Retail.dll of 28,708,352 bytes).
   It changes three places in the game's memory and nothing else: no hooks, no threads, no network, no files.
   1. paw_battle: how many units of an army with its reinforcements a campaign battle lets on the field, 40 -> BATTLE. The number stands inside an instruction (mov eax,40)
      at Empire.Retail.dll + 0x74D6F5, where the campaign makes the battle. paw_battle_off puts 40 back.
   2. paw_bar: the widest the bar with the unit cards gets in battle. The game allows its own width + (screen width - 1600) (fsub [1600.0] at Empire.Retail.dll + 0x1131E36);
      the instruction is pointed to our number BAR instead, so the bar fills the room between the unit's panel and the map. paw_bar_off puts the game's number back.
   3. paw_army41: how many units a land army can have, 20 -> LIMIT. The number is at Empire.Retail.dll + 0x19A0C90 (+ 0x19A0C94 is ships, not touched). The same code as in
      paw_army41.dll of the mod "Armies of 41 units". The game saves this number with the campaign; 1 and 2 are not saved.
   Each is written only if the bytes around the place are the known ones and the number is the game's own. */
#include <windows.h>
#include <string.h>
typedef unsigned int u32;
#define LIMIT 41                    /* units in a land army */
#define LAND 0x19A0C90u
#define SEA  0x19A0C94u
#define GET_LAND 0x77FB90u          /* mov eax,[land]; ret */
#define GET_SEA  0x77FBA0u          /* mov eax,[sea]; ret */
#define BATTLE 82                   /* units of an army and its reinforcements on the battlefield */
#define AS_TEXT_(x) #x
#define AS_TEXT(x) AS_TEXT_(x)
#define PUSHSTRING 0xF4B2F0u
#define BATTLE_CODE 0x74D6EEu       /* cmp byte [edi+10Ah],0; mov eax,40; mov ecx,20; cmovz eax,ecx */
static const unsigned char BCODE[20] = { 0x80,0xbf,0x0a,0x01,0x00,0x00,0x00,0xb8,0x28,0x00,0x00,0x00,0xb9,0x14,0x00,0x00,0x00,0x0f,0x44,0xc1 };
#define BAR 1290.0f
#define BAR_CODE 0x1131E31u         /* call ..; fsub [1600.0]; mov ecx,[ebx+74h]; mov eax,[ebx+78h]; mov esi,eax; mov [esp+24h],eax; imul ecx,edi */
#define BAR_OLD 0x1797A58u          /* the game's 1600.0 */
static const unsigned char CCODE[7] = { 0xe8,0xea,0x07,0xf3,0xff,0xd8,0x25 }, CAFTER[14] = { 0x8b,0x4b,0x74,0x8b,0x43,0x78,0x8b,0xf0,0x89,0x44,0x24,0x24,0x0f,0xaf };
static const unsigned char PUSH[24] = { 0x55,0x8b,0x6c,0x24,0x0c,0x85,0xed,0x75,0x10,0x8b,0x4c,0x24,0x08,0x8b,0x41,0x08,0x89,0x68,0x04,0x83,0x41,0x08,0x08,0x5d };
typedef void (__cdecl *pushstring_t)(void *L, const char *s);

#ifdef TEST
static unsigned char *fake;
static pushstring_t test_push;
static u32 base(void) { return (u32)fake; }
#else
static u32 base(void) { return (u32)GetModuleHandleA("empire.retail.dll"); }
#endif

static int put(unsigned char *p, u32 v)
{
    DWORD old, x;
    if (!VirtualProtect(p, 4, PAGE_EXECUTE_READWRITE, &old)) return 0;
    memcpy(p, &v, 4);
    VirtualProtect(p, 4, old, &x); FlushInstructionCache(GetCurrentProcess(), p, 4);
    return 1;
}

static const char *battle_limit(u32 b, u32 from, u32 to, const char *already, const char *done)
{
    unsigned char *p = (unsigned char *)(b + BATTLE_CODE); u32 now;
    memcpy(&now, p + 8, 4);
    if (memcmp(p, BCODE, 8) || memcmp(p + 12, BCODE + 12, 8)) return "wrong game build";
    if (now == to) return already;
    if (now != from) return "another number, left alone";
    if (!put(p + 8, to)) return "not set";
    return done;
}

/* Our number lies in memory of its own that is never given back: Lua unloads this DLL when a campaign ends, and the instruction must not point into it then.
   Its two words after the number are a mark, so the next copy of the DLL knows its own. */
static const char *bar(u32 b, int on)
{
    unsigned char *p = (unsigned char *)(b + BAR_CODE); u32 now; static const u32 MARK[2] = { 0x57415031, 0x32384241 }; float *f; int ours = 0;
    if (memcmp(p, CCODE, sizeof CCODE) || memcmp(p + 11, CAFTER, sizeof CAFTER) || *(const float *)(b + BAR_OLD) != 1600.0f) return "wrong game build";
    memcpy(&now, p + 7, 4);
    if (now != b + BAR_OLD) {
        __try { ours = !memcmp((const void *)(now + 4), MARK, 8); } __except (EXCEPTION_EXECUTE_HANDLER) { ours = 0; }
        if (!ours) return "another number, left alone";
    }
    if (!on) return !ours ? "already narrow" : put(p + 7, b + BAR_OLD) ? "narrow" : "not set";
    if (ours) return "already wide";
    f = (float *)VirtualAlloc(0, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!f) return "not set";
    *f = BAR; memcpy(f + 1, MARK, 8);
    if (put(p + 7, (u32)f)) return "wide";
    VirtualFree(f, 0, MEM_RELEASE); return "not set";
}

static const char *battle(u32 b)     { return battle_limit(b, 40, BATTLE, "already " AS_TEXT(BATTLE), "set to " AS_TEXT(BATTLE)); }
static const char *battle_off(u32 b) { return battle_limit(b, BATTLE, 40, "already 40", "set to 40"); }

static const char *bar_on(u32 b)     { return bar(b, 1); }
static const char *bar_off(u32 b)    { return bar(b, 0); }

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

static int answer(void *L, const char *(*what)(u32))
{
    const char *r; u32 b = base();
    __try {
        if (!b || memcmp((const void *)(b + PUSHSTRING), PUSH, sizeof PUSH)) return 0;      /* unknown build: Lua gets nothing back */
        r = what(b);
    } __except (EXCEPTION_EXECUTE_HANDLER) { return 0; }
#ifdef TEST
    test_push(L, r);
#else
    ((pushstring_t)(b + PUSHSTRING))(L, r);
#endif
    return 1;
}

__declspec(dllexport) int __cdecl paw_army41(void *L)     { return answer(L, raise_limit); }
__declspec(dllexport) int __cdecl paw_battle(void *L)     { return answer(L, battle); }
__declspec(dllexport) int __cdecl paw_battle_off(void *L) { return answer(L, battle_off); }
__declspec(dllexport) int __cdecl paw_bar(void *L)        { return answer(L, bar_on); }
__declspec(dllexport) int __cdecl paw_bar_off(void *L)    { return answer(L, bar_off); }

#ifdef TEST
#include "test_part.h"
#endif
BOOL WINAPI DllMain(HINSTANCE h, DWORD why, LPVOID x) { (void)x; if (why == DLL_PROCESS_ATTACH) DisableThreadLibraryCalls(h); return TRUE; }
