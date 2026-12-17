// The PS4 port's own additions to the platform layer. They are not part of runtime/src/platform.h (the shared
// interface, which the port changes in no line): nothing in the shared code calls them.
#pragma once

#include <cstdint>

namespace nx::plat {

// The largest free piece of direct memory as of the last second (memguard_ps4.cpp).
uint64_t direct_memory_free();

// A storyboard of the next frame was asked for (L3 + R3 held a second). Once per ask.
bool take_diag_request();

}  // namespace nx::plat
