/* a made-up game image: test_set(damage) makes it; test_get() returns the battle number, the number the bar's instruction points to, "both pages read-only again" and "something else changed" */
typedef long (__cdecl *toint_t)(void *, int); typedef void (__cdecl *pushint_t)(void *, long);
static unsigned char *copy_; static const u32 IMGSZ = 0x1798000u; static float other = 1700.0f;
static void page(u32 a, DWORD how) { DWORD o; VirtualProtect(fake + (a & ~0xfffu), 0x1000, how, &o); }
__declspec(dllexport) int __cdecl test_set(void *L)
{
    HMODULE l = GetModuleHandleA("lua5.1.dll"); u32 d = (u32)((toint_t)GetProcAddress(l, "lua_tointeger"))(L, 1), x;
    test_push = (pushstring_t)GetProcAddress(l, "lua_pushstring");
    if (!copy_) copy_ = VirtualAlloc(0, IMGSZ, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (d == 9) { fake = 0; return 0; }
    if (!fake) fake = VirtualAlloc(0, IMGSZ, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    page(BATTLE_CODE, PAGE_READWRITE); page(BAR_CODE, PAGE_READWRITE);
    memset(fake + 0x74D000, 0x90, 0x1000); memcpy(fake + BATTLE_CODE, BCODE, 20); memcpy(fake + PUSHSTRING, PUSH, 24);
    memset(fake + 0x1131000, 0x90, 0x1000); memcpy(fake + BAR_CODE, CCODE, 7); x = (u32)fake + BAR_OLD; memcpy(fake + BAR_CODE + 7, &x, 4); memcpy(fake + BAR_CODE + 11, CAFTER, 14);
    *(float *)(fake + BAR_OLD) = d == 8 ? 1601.0f : 1600.0f;
    if (d == 1) fake[PUSHSTRING + 5] ^= 1; if (d == 4) fake[BATTLE_CODE + 1] ^= 1; if (d == 5) fake[BATTLE_CODE + 19] ^= 1; if (d == 6) fake[BATTLE_CODE + 8] = 80;
    if (d == 2) fake[BAR_CODE + 5] ^= 1; if (d == 3) fake[BAR_CODE + 24] ^= 1; if (d == 7) { x = (u32)&other; memcpy(fake + BAR_CODE + 7, &x, 4); } if (d == 10) { x = 16; memcpy(fake + BAR_CODE + 7, &x, 4); }
    page(BATTLE_CODE, PAGE_EXECUTE_READ); page(BAR_CODE, PAGE_EXECUTE_READ); memcpy(copy_, fake, IMGSZ); return 0;
}
__declspec(dllexport) int __cdecl test_get(void *L)
{
    pushint_t pi = (pushint_t)GetProcAddress(GetModuleHandleA("lua5.1.dll"), "lua_pushinteger"); MEMORY_BASIC_INFORMATION m, n; u32 a; long v = -1;
    VirtualQuery(fake + BATTLE_CODE, &m, sizeof m); VirtualQuery(fake + BAR_CODE, &n, sizeof n); memcpy(&a, fake + BAR_CODE + 7, 4); if (a > 65536) v = (long)*(const float *)a;
    pi(L, *(int *)(fake + BATTLE_CODE + 8)); pi(L, v); pi(L, m.Protect == PAGE_EXECUTE_READ && n.Protect == PAGE_EXECUTE_READ);
    memcpy(copy_ + BATTLE_CODE + 8, fake + BATTLE_CODE + 8, 4); memcpy(copy_ + BAR_CODE + 7, fake + BAR_CODE + 7, 4); pi(L, memcmp(copy_, fake, IMGSZ) != 0); return 4;
}
