// The PS4 player's game code (NX_GAME_DYNAMIC, CMake's NX_GAME_FROM_FOLDER): game/ps4-x64/<game>_game.prx from the game
// folder, built on the player's computer from their own copy (ps4/build-game-prx.sh) and loaded here with
// sceKernelLoadStartModule. The package holds no game code. Like the Windows DLL, the module cannot import the
// runtime's calls by name: they are handed to it with nx_game_bind (game_abi.cpp), and the module's tables and
// functions are looked up with sceKernelDlsym. Not built into the player without NX_GAME_DYNAMIC.
#if defined(__ORBIS__) && defined(NX_GAME_DYNAMIC)

#include <unistd.h>

#include <cstring>
#include <string>

#include <nx/cpu.h>
#include <nx/game.h>
#include <nx/runtime.h>

#include "platform.h"

// loader.cpp
void nx_hook(nx::CPU& c, uint64_t pc);
bool nx_detour(nx::CPU& c, uint64_t pc);

// libkernel
extern "C" int sceKernelLoadStartModule(const char* path, size_t args, const void* argp, unsigned flags, void* opt, int* res);
extern "C" int sceKernelDlsym(int handle, const char* symbol, void** address);

namespace nx::plat {

namespace {
int g_game_lib = -1;
void* sym(const char* name) {
    void* a = nullptr;
    return g_game_lib >= 0 && sceKernelDlsym(g_game_lib, name, &a) == 0 ? a : nullptr;
}
using LongJmpFn = void (*)(uint64_t, uint64_t);
LongJmpFn g_game_longjmp = nullptr;
}  // namespace

std::string load_game(const std::string& folder) {
    const std::string lib = folder + "/game/ps4-x64/" + nx::game::kInfo.id + "_game.prx";
    if (access(lib.c_str(), R_OK) != 0) return "missing " + lib;
    int res = 0;
    const int h = sceKernelLoadStartModule(lib.c_str(), 0, nullptr, 0, nullptr, &res);
    if (h < 0) return "sceKernelLoadStartModule failed (" + std::to_string(unsigned(h)) + "): " + lib;
    g_game_lib = h;
    auto abi = reinterpret_cast<const char* (*)()>(sym("nx_game_abi"));
    auto jmp = reinterpret_cast<LongJmpFn>(sym("nx_game_longjmp"));
    auto bind = reinterpret_cast<void (*)(const void*, size_t)>(sym("nx_game_bind"));
    if (!abi || !jmp || !bind || !sym("nx_module_main") || !sym("nx_module_sdk")) return "not a game library: " + lib;
    if (std::strcmp(abi(), NX_GAME_ABI) != 0) return "abi " + std::string(abi()) + " (this version's: " + NX_GAME_ABI + ")";
    // The runtime's calls, in the order of game_abi.cpp's Api
    struct Api {
        void (*call)(nx::CPU&, uint64_t);
        void (*svc)(nx::CPU&, uint32_t, uint64_t);
        uint64_t (*mrs)(nx::CPU&, uint32_t);
        void (*msr)(nx::CPU&, uint32_t, uint64_t);
        void (*unimpl)(nx::CPU&, uint64_t, const char*);
        void (*hook)(nx::CPU&, uint64_t);
        void (*trace_sp)(nx::CPU&, uint64_t);
        bool (*detour)(nx::CPU&, uint64_t);
    } api = {&nx::call, &nx::svc, &nx::mrs, &nx::msr, &nx::unimpl, &nx_hook, &nx::trace_sp, &nx_detour};
    bind(&api, sizeof api);
    if (auto variant = reinterpret_cast<size_t (*)(const char**, const uint32_t**)>(sym("nx_game_variant"))) {
        const char* module = nullptr;
        const uint32_t* words = nullptr;
        if (size_t n = variant(&module, &words); n && module && words) nx::VariantRegistrar(module, words, n);
    }
    g_game_longjmp = jmp;
    return "";
}

void game_set_variant(bool on, uint64_t lo, uint64_t hi) {
    if (auto set = reinterpret_cast<void (*)(bool, uint64_t, uint64_t)>(sym("nx_game_set_variant"))) set(on, lo, hi);
}

const nx::ModuleInfo* game_module(const char* name) {
    return static_cast<const nx::ModuleInfo*>(sym((std::string("nx_module_") + name).c_str()));
}

[[noreturn]] void game_longjmp(uint64_t buf, uint64_t val) {
    g_game_longjmp(buf, val);
    std::abort();
}

bool load_game_or_explain() {
    const std::string why = load_game(data_root());
    if (why.empty()) return true;
    // No window to show it in yet: the log says what to do (nx.log in the data folder).
    nx::log("platform: no playable game folder in %s: %s. Build the game's module on your computer "
            "(ps4/build-game-prx.sh) and copy game/ps4-x64/ and romfs.pak, spirv.pak there.",
            data_root().c_str(), why.c_str());
    return false;
}

}  // namespace nx::plat

#endif
