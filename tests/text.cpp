#include <windows.h>
#include <cstdio>
#include <string>
#include <cassert>

int main() {
    assert(GetACP()==949);
    HWND e = CreateWindowExW(0,L"EDIT",L"",ES_AUTOHSCROLL,0,0,300,32,
                             nullptr,nullptr,GetModuleHandleW(nullptr),nullptr);
    assert(e && IsWindowUnicode(e));
    wchar_t value[64]{};
    const wchar_t jamo[] = L"\u1112\u1161\u11AB\u1100\u1173\u11AF";
    int n = NormalizeString(NormalizationC,jamo,-1,value,64);
    assert(n==3 && std::wstring(value)==L"\uD55C\uAE00");
    std::wstring sample = std::wstring(value) + L" ABC 123";
    for (auto ch : sample) SendMessageW(e,WM_CHAR,ch,1);
    GetWindowTextW(e,value,64);
    assert(value==sample);
    puts("PASS stage8 Hangul NFC + WM_CHAR");
    // Only run on a dedicated, empty disposable test desktop.
    if (!OpenClipboard(e)) { puts("Clipboard unavailable"); return 2; }
    SetLastError(0);
    bool empty = !CountClipboardFormats() && !GetLastError();
    CloseClipboard();
    if (!empty) { puts("Nonempty clipboard, no change"); return 3; }
    SendMessageW(e,EM_SETSEL,0,-1);
    SendMessageW(e,WM_COPY,0,0);
    assert(IsClipboardFormatAvailable(CF_UNICODETEXT));
    DWORD sequence = GetClipboardSequenceNumber();
    SetWindowTextW(e,L"");
    SendMessageW(e,WM_PASTE,0,0);
    GetWindowTextW(e,value,64);
    assert(value==sample);
    if (OpenClipboard(e)) {
        if (GetClipboardSequenceNumber()==sequence) EmptyClipboard();
        CloseClipboard();
    }
    DestroyWindow(e);
    puts("PASS stage8 CF_UNICODETEXT copy and paste");
}
