#include "../engine/KoreanEdit.h"
#include <cstdio>
#include <cassert>

int main(int argc, char** argv) {
    printf("EDIT x%u ACP=%u\n", unsigned(sizeof(void*)*8), GetACP());
    assert(argc == 2 && GetACP() == unsigned(atoi(argv[1])));
    HWND edit = CreateWindowExW(0,L"EDIT",nullptr,ES_MULTILINE,0,0,300,80,
                                nullptr,nullptr,GetModuleHandleW(nullptr),nullptr);
    if (!edit) { printf("EDIT creation error %lu\n", GetLastError()); return 2; }
    std::string sample = "\xc7\xd1\xb1\xdb";
    wchar_t text[64] = {};
    SetWindowTextA(edit,sample.c_str());
    GetWindowTextW(edit,text,64);
    printf("Native ANSI input match=%d\n", std::wstring(text)==L"한글");
    SetWindowTextW(edit,L"한글");
    char raw[64] = {};
    GetWindowTextA(edit,raw,64);
    printf("Native ANSI output match=%d\n", std::string(raw)==sample);
    std::string out;
    assert(cp949::write(edit,"ID "+sample+"\r\n123"));
    GetWindowTextW(edit,text,64);
    assert(std::wstring(text)==L"ID 한글\r\n123");
    assert(!cp949::write(edit,"\x81") && !cp949::write(edit,std::string("a\0b",3)));
    assert(cp949::read(edit,out) && out=="ID "+sample+"\r\n123");
    assert(SetWindowTextW(edit,L"한글"));
    assert(cp949::read(edit,out) && out==sample);
    assert(SetWindowTextW(edit,L"\U0001F600"));
    assert(!cp949::read(edit,out) && out==sample);
    assert(cp949::write(edit,"") && cp949::read(edit,out) && out.empty());
    DestroyWindow(edit);
    puts("PASS CP949 edit bridge: input, output, CRLF, invalid bytes, loss, empty");
}
