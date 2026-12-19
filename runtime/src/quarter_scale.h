// A quality scale from config.txt (NX_SHADOW_SCALE=0.75, ...): read as a number, rounded to a step of 0.25 and kept
// between lo and hi. Not set (or not a number): def.
#pragma once

#include <algorithm>
#include <cmath>
#include <cstdlib>

inline float quarter_scale(const char* name, float def, float lo = 0.25f, float hi = 1.0f) {
    const char* e = std::getenv(name);
    if (!e || !*e) return def;
    char* end = nullptr;
    const float v = std::strtof(e, &end);
    if (end == e || !std::isfinite(v)) return def;
    return std::clamp(std::floor(v * 4.0f + 0.5f) / 4.0f, lo, hi);
}
