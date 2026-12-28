#include <windows.h>
#include <climits>

// Explicitly entered by the host on the thread doing the conversion.
namespace {
thread_local LCID saved;
thread_local unsigned depth;
constexpr LCID korean = 0x0412;
}
#define API extern "C" __declspec(dllexport) int __cdecl

API ls_begin() {
    if (depth == UINT_MAX) return 0;
    if (!depth) {
        saved = GetThreadLocale();
        if (!saved || !SetThreadLocale(korean)) return 0;
    }
    if (GetThreadLocale() != korean) {
        if (!depth) SetThreadLocale(saved);
        return 0;
    }
    ++depth;
    return 1;
}

API ls_end() {
    if (!depth) return 0;
    if (depth == 1 && !SetThreadLocale(saved)) return 0;
    --depth;
    return 1;
}

// Explicit lengths allow embedded NULs. A zero capacity queries the size.
// On failure callers must discard output, including any partial conversion.
API ls_decode(const char* data, int size, wchar_t* result, int capacity) {
    if (!depth || GetThreadLocale() != korean || !data || size < 0 ||
        capacity < 0 || (capacity && !result)) return -1;
    if (!size) return 0;
    int count = MultiByteToWideChar(CP_THREAD_ACP, MB_ERR_INVALID_CHARS,
        data, size, result, capacity);
    return count ? count : -1;
}

API ls_encode(const wchar_t* text, int size, char* result, int capacity) {
    if (!depth || GetThreadLocale() != korean || !text || size < 0 ||
        capacity < 0 || (capacity && !result)) return -1;
    if (!size) return 0;
    BOOL replaced = FALSE;
    int count = WideCharToMultiByte(CP_THREAD_ACP, WC_NO_BEST_FIT_CHARS,
        text, size, result, capacity, nullptr, &replaced);
    return count && !replaced ? count : -1;
}
