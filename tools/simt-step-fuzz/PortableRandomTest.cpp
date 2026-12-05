// Checks simt::core's draws against values that libc++'s distributions give
// for the same engine and seed. A failure on any platform means generated
// programs and random schedules no longer match the recorded fuzz suites.

#include "simt-step/core/PortableRandom.h"

#include <cstdint>
#include <cstdio>
#include <random>
#include <type_traits>

namespace {

int failures = 0;

template <class T> void expectEq(const char *what, int i, T got, T want) {
    if (got == want)
        return;
    ++failures;
    if constexpr (std::is_integral_v<T>)
        std::fprintf(stderr, "%s[%d]: got %lld, want %lld\n", what, i,
                     static_cast<long long>(got), static_cast<long long>(want));
    else
        std::fprintf(stderr, "%s[%d]: got %a, want %a\n", what, i,
                     static_cast<double>(got), static_cast<double>(want));
}

void expectEq(const char *what, int i, std::uint64_t got, std::uint64_t want) {
    if (got == want)
        return;
    ++failures;
    std::fprintf(stderr, "%s[%d]: got %llu, want %llu\n", what, i,
                 static_cast<unsigned long long>(got),
                 static_cast<unsigned long long>(want));
}

} // namespace

int main() {
    std::mt19937_64 eng(1);

    const int int09[] = {8, 8, 9, 4, 9, 0, 0, 0};
    for (int i = 0; i < 8; ++i)
        expectEq("uniformInt(0, 9)", i, simt::core::uniformInt(eng, 0, 9),
                 int09[i]);

    const int intNeg[] = {24, 25, 22, -2, 12, 1, 24, 23};
    for (int i = 0; i < 8; ++i)
        expectEq("uniformInt(-3, 29)", i, simt::core::uniformInt(eng, -3, 29),
                 intNeg[i]);

    const std::uint64_t counts[] = {2, 3, 7, 100, 1000};
    const std::uint64_t indices[] = {1, 1, 0, 74, 167};
    for (int i = 0; i < 5; ++i)
        expectEq("uniformIndex", i, simt::core::uniformIndex(eng, counts[i]),
                 indices[i]);

    const double units[] = {0x1.91f1cb18ce1afp-2, 0x1.0f53f16c838fdp-1,
                            0x1.97ee7085c36aap-2, 0x1.85d9f2adb6b62p-3};
    for (int i = 0; i < 4; ++i)
        expectEq("uniformUnit", i, simt::core::uniformUnit(eng), units[i]);

    // The draws above must also consume the same number of engine outputs.
    expectEq("next raw draw", 0, eng(), std::uint64_t{11012535586707491004u});

    if (failures == 0)
        std::printf("portable random: all draws match\n");
    return failures == 0 ? 0 : 1;
}
