/* a made-up game image: test_set(land, sea, damage) makes it, test_get() returns land, sea and "something else changed" */
typedef long (__cdecl *toint_t)(void *, int); typedef void (__cdecl *pushint_t)(void *, long);
static unsigned char *copy_; static const u32 IMGSZ = 0x19A2000u;
__declspec(dllexport) int __cdecl test_set(void *L)
{
    HMODULE l = GetModuleHandleA("lua5.1.dll"); toint_t ti = (toint_t)GetProcAddress(l, "lua_tointeger"); u32 dmg = (u32)ti(L, 3), b;
    test_push = (pushstring_t)GetProcAddress(l, "lua_pushstring");
    if (!copy_) copy_ = VirtualAlloc(0, IMGSZ, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (dmg == 9) { fake = 0; return 0; }
    if (!fake) fake = VirtualAlloc(0, IMGSZ, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    b = (u32)fake; memset(fake + 0x19A0000, 0x5A, 0x1000); memcpy(fake + PUSHSTRING, PUSH, 24);
    fake[GET_LAND] = 0xA1; *(u32 *)(fake + GET_LAND + 1) = b + LAND; fake[GET_LAND + 5] = 0xC3;
    fake[GET_SEA] = 0xA1; *(u32 *)(fake + GET_SEA + 1) = b + SEA; fake[GET_SEA + 5] = 0xC3;
    *(u32 *)(fake + LAND) = (u32)ti(L, 1); *(u32 *)(fake + SEA) = (u32)ti(L, 2);
    if (dmg == 1) fake[PUSHSTRING + 5] ^= 1; if (dmg == 2) *(u32 *)(fake + GET_LAND + 1) += 4; if (dmg == 3) fake[GET_SEA] = 0x90;
    memcpy(copy_, fake, IMGSZ); return 0;
}
__declspec(dllexport) int __cdecl test_get(void *L)
{
    pushint_t pi = (pushint_t)GetProcAddress(GetModuleHandleA("lua5.1.dll"), "lua_pushinteger");
    pi(L, *(int *)(fake + LAND)); pi(L, *(int *)(fake + SEA)); *(u32 *)(copy_ + LAND) = *(u32 *)(fake + LAND); pi(L, memcmp(copy_, fake, IMGSZ) != 0); return 3;
}
