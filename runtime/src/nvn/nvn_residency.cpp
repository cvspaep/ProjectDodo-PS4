// Texture residency (from SMW, PS4: iHaiDeeZ/SMW, MIT): the 4.5 GiB of direct memory hold the guest's memory and every GPU image. The game
// keeps the textures of the areas it visited, and so the images: a long session (the world map, then a course's
// Wonder) ran direct memory out, every new image failed (vkAllocateMemory -2) and the game came to a halt. So when
// direct memory is low the images of textures no draw sampled for a while are freed, oldest first, through the grave
// (once no submit in flight can use them). Their texels are still in guest memory: the next draw that samples one
// makes and uploads the image again, as for a texture used the first time. Never freed: images the GPU wrote
// (render targets, storage), ones given texels by nvnTextureWriteTexels (they are not in guest memory), ones shared
// with another texture, and ones whose ASTC blocks are being decoded in the background.
//   NX_EVICT_LOW_MB=<MiB>  free textures below this much free direct memory (default 400; 0: never)
//   NX_EVICT_AGE_S=<s>     a texture not sampled for this long may go (default 10; 1 right after a failed allocation)
#include <algorithm>
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <mutex>
#include <shared_mutex>
#include <unordered_set>
#include <vector>

#include "nvn.h"
#include "nvn_vk.h"
#include "platform.h"
#if defined(__ORBIS__)
#include "ps4/ps4_hooks.h"  // plat::direct_memory_free (not part of platform.h)
#endif

namespace nx::nvn {

namespace {

std::atomic<int64_t> g_image_bytes{0}, g_images{0};
std::atomic<bool> g_failed{false};
std::atomic<uint64_t> g_evicted{0}, g_evicted_bytes{0}, g_alloc_failures{0};
constexpr double kMiB = 1024.0 * 1024.0;

uint64_t env_u64(const char* name, uint64_t fallback) {
    const char* e = std::getenv(name);
    return e && *e ? std::strtoull(e, nullptr, 10) : fallback;
}

bool evictable(const Texture& t, const GpuImage& img) {
    return img.image && img.memory && img.uploaded && !img.rendered && !img.texels && !img.storage &&
           !t.has_writes.load(std::memory_order_relaxed);
}

}  // namespace

void image_memory_add(int64_t bytes) {
    g_image_bytes.fetch_add(bytes, std::memory_order_relaxed);
    g_images.fetch_add(bytes > 0 ? 1 : -1, std::memory_order_relaxed);
}

void residency_alloc_failed() {
    g_alloc_failures.fetch_add(1, std::memory_order_relaxed);
    g_failed.store(true, std::memory_order_relaxed);
}

void residency_tick() {
    static const uint64_t low = env_u64("NX_EVICT_LOW_MB",
#if defined(__ORBIS__)
                                        400
#else
                                        0
#endif
                                        ) << 20;
    static const uint64_t age_ns = env_u64("NX_EVICT_AGE_S", 10) * 1000000000ull;
    static uint64_t submits = 0;
    if (!low) return;
    const bool failed = g_failed.exchange(false, std::memory_order_relaxed);
    if (!failed && ++submits % 30) return;  // the free memory is measured once a second anyway
#if defined(__ORBIS__)
    const uint64_t free_now = plat::direct_memory_free();
#else
    const uint64_t free_now = UINT64_MAX;  // only the PS4 reports it
#endif
    if (!failed && free_now >= low) return;
    // Enough to be back over the line with 256 MiB to spare; after a failure at least 64 MiB whatever it says.
    const uint64_t want = std::max<uint64_t>(free_now < low + (256ull << 20) ? low + (256ull << 20) - free_now : 0,
                                             failed ? 64ull << 20 : 0);
    if (!want) return;
    const uint64_t now = plat::monotonic_ns(), min_age = failed ? 1000000000ull : age_ns;
    struct Candidate {
        Texture* t;
        uint64_t sampled, bytes;
    };
    std::vector<Candidate> picks;
    uint64_t freed = 0;
    std::lock_guard lk(objects_lock());  // no texture made or destroyed meanwhile
    {
        std::vector<Candidate> all;
        std::unordered_set<const GpuImage*> seen;
        for (auto& [key, o] : objects()) {
            auto* t = dynamic_cast<Texture*>(o.get());
            if (!t || !t->image || t->image.use_count() != 1) continue;  // shared images stay
            uint64_t sampled = t->last_sampled.load(std::memory_order_relaxed);
            if (!sampled || now - sampled < min_age) continue;  // never sampled (a copy's source...): not known idle
            if (!evictable(*t, *t->image) || !seen.insert(t->image.get()).second) continue;
            all.push_back({t, sampled, t->image->bytes});
        }
        std::sort(all.begin(), all.end(), [](const Candidate& a, const Candidate& b) { return a.sampled < b.sampled; });
        for (const Candidate& c : all) {
            if (freed >= want) break;
            picks.push_back(c);
            freed += c.bytes;
        }
    }
    for (const Candidate& c : picks) retire_image(std::move(c.t->image));  // made again on its next draw
    g_evicted.fetch_add(picks.size(), std::memory_order_relaxed);
    g_evicted_bytes.fetch_add(freed, std::memory_order_relaxed);
    static uint64_t logged = 0;
    if (logged++ < 20 || logged % 50 == 0)
        log("nvn/vk: direct memory %s (%.0f MiB free): %zu textures not drawn for %.0f s or more freed, %.0f MiB "
            "(drawn again, they are uploaded again)",
            failed ? "ran out" : "low", double(free_now == UINT64_MAX ? 0 : free_now) / kMiB, picks.size(),
            double(min_age) / 1e9, double(freed) / kMiB);
}

// One line for the memory guard: the images of textures by kind (uploaded from guest memory, rendered by the GPU,
// given texels by the CPU), what is waiting in the grave, and what the residency has freed so far.
void gpu_memory_report(char* out, size_t size) {
    uint64_t uploaded = 0, rendered = 0, texels = 0, other = 0, n_up = 0, n_rt = 0;
    {
        std::shared_lock lk(objects_lock());
        std::unordered_set<const GpuImage*> seen;
        for (auto& [key, o] : objects()) {
            auto* t = dynamic_cast<Texture*>(o.get());
            if (!t || !t->image || !seen.insert(t->image.get()).second) continue;
            const GpuImage& img = *t->image;
            if (img.rendered || img.storage) rendered += img.bytes, n_rt++;
            else if (img.texels) texels += img.bytes;
            else if (img.uploaded) uploaded += img.bytes, n_up++;
            else other += img.bytes;
        }
    }
    const int64_t all = g_image_bytes.load(std::memory_order_relaxed);
    const uint64_t live = uploaded + rendered + texels + other;
    std::snprintf(out, size,
                  "GPU images %.0f MiB (%lld): textures %.0f MiB (%llu), render targets %.0f MiB (%llu), CPU-written "
                  "%.0f MiB, not filled yet %.0f MiB, freed or reused later %.0f MiB; residency freed %llu (%.0f MiB), "
                  "%llu allocations failed",
                  double(all) / kMiB, (long long)g_images.load(), double(uploaded) / kMiB, (unsigned long long)n_up,
                  double(rendered) / kMiB, (unsigned long long)n_rt, double(texels) / kMiB, double(other) / kMiB,
                  double(all > int64_t(live) ? uint64_t(all) - live : 0) / kMiB,
                  (unsigned long long)g_evicted.load(), double(g_evicted_bytes.load()) / kMiB,
                  (unsigned long long)g_alloc_failures.load());
}

}  // namespace nx::nvn
