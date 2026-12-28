#pragma once
#include <windows.h>
#include <climits>
#include <string>

// CP949 byte API for a Unicode EDIT owned by the calling UI thread.
namespace cp949 {
inline bool decode(const std::string& bytes, std::wstring& text) {
    if (bytes.size() > INT_MAX || bytes.find('\0') != std::string::npos) return false;
    if (bytes.empty()) { text.clear(); return true; }
    std::wstring tmp(bytes.size(), L'\0');
    int n = MultiByteToWideChar(949, MB_ERR_INVALID_CHARS, bytes.data(),
        int(bytes.size()), tmp.data(), int(tmp.size()));
    if (!n) return false;
    tmp.resize(n);
    text.swap(tmp);
    return true;
}

inline bool encode(const std::wstring& text, std::string& bytes) {
    if (text.size() > INT_MAX / 2) return false;
    if (text.empty()) { bytes.clear(); return true; }
    std::string tmp(text.size() * 2, '\0');
    BOOL substituted = FALSE;
    int n = WideCharToMultiByte(949, WC_NO_BEST_FIT_CHARS, text.data(),
        int(text.size()), tmp.data(), int(tmp.size()), nullptr, &substituted);
    if (!n || substituted) return false;
    tmp.resize(n);
    std::wstring check;
    if (!decode(tmp, check) || check != text) return false;
    bytes.swap(tmp);
    return true;
}

inline bool localEdit(HWND edit) {
    return IsWindowUnicode(edit) && GetWindowThreadProcessId(edit,nullptr)==GetCurrentThreadId();
}

inline bool write(HWND edit, const std::string& bytes) {
    std::wstring text;
    std::string check;
    return localEdit(edit) && decode(bytes, text) && encode(text, check)
        && check == bytes && SetWindowTextW(edit, text.c_str());
}

inline bool read(HWND edit, std::string& bytes) {
    if (!localEdit(edit)) return false;
    SetLastError(0);
    int n = GetWindowTextLengthW(edit);
    if (n < 0 || n == INT_MAX || (!n && GetLastError())) return false;
    std::wstring text(n + 1, L'\0');
    if (GetWindowTextW(edit, text.data(), n + 1) != n) return false;
    text.resize(n);
    return encode(text, bytes);
}
}
