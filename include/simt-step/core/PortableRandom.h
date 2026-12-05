#pragma once

#include <bit>
#include <cstdint>
#include <limits>
#include <random>
#include <type_traits>

namespace simt::core {

// Uniform draws from a std::mt19937_64 with a fixed algorithm. The standard
// leaves std::uniform_*_distribution to the library, so the same seed gives
// different draws with libc++ and libstdc++. These functions copy what libc++
// does for this engine, which the recorded fuzz suites were generated with, so
// every platform reproduces them.

// A value in [0, range): take the low w bits of one engine output, where w is
// the bit width of range - 1, and reject values >= range. A range of 0 means
// the full width of UInt.
template <class UInt>
UInt uniformBelow(std::mt19937_64 &eng, UInt range) {
    static_assert(std::is_unsigned_v<UInt> && sizeof(UInt) <= 8);
    if (range == 0)
        return static_cast<UInt>(eng());
    if (range == 1)
        return 0;
    constexpr unsigned digits = std::numeric_limits<UInt>::digits;
    unsigned w = digits - static_cast<unsigned>(std::countl_zero(range)) - 1u;
    if ((range & (std::numeric_limits<UInt>::max() >> (digits - w))) != 0)
        ++w;
    const std::uint64_t mask = ~std::uint64_t{0} >> (64 - w);
    UInt u;
    do {
        u = static_cast<UInt>(eng() & mask);
    } while (u >= range);
    return u;
}

// std::uniform_int_distribution<int>(lo, hi)(eng) as libc++ computes it.
inline int uniformInt(std::mt19937_64 &eng, int lo, int hi) {
    const std::uint32_t range = static_cast<std::uint32_t>(hi) -
                                static_cast<std::uint32_t>(lo) + 1u;
    if (range == 0)
        return static_cast<int>(static_cast<std::uint32_t>(eng()));
    return static_cast<int>(uniformBelow<std::uint32_t>(eng, range) +
                            static_cast<std::uint32_t>(lo));
}

// std::uniform_int_distribution<std::uint64_t>(0, count - 1)(eng) as libc++
// computes it, for count >= 1.
inline std::uint64_t uniformIndex(std::mt19937_64 &eng, std::uint64_t count) {
    return uniformBelow<std::uint64_t>(eng, count);
}

// std::uniform_real_distribution<double>(0.0, 1.0)(eng) as libc++ computes
// it: generate_canonical<double, 53> divides one 64-bit draw by 2^64.
inline double uniformUnit(std::mt19937_64 &eng) {
    constexpr double twoTo64 = 18446744073709551616.0;
    return static_cast<double>(eng()) / twoTo64;
}

} // namespace simt::core
