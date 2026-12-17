// PS4-only parts of the platform layer that are not in platform.h (that interface is the same on every platform).
#pragma once

#include <cstdint>

namespace nx::plat {

// The largest free piece of direct memory as of the last second (memguard_ps4.cpp).
uint64_t direct_memory_free();
// A storyboard of the next frame was asked for (L3 + R3 held a second). Once per ask.
bool take_diag_request();

}  // namespace nx::plat
