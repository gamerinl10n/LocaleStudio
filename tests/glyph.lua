local ffi = require("ffi")
ffi.cdef[[
unsigned int __stdcall GetACP(void);
void * __stdcall CreateWindowExW(unsigned long, const unsigned short*,const unsigned short*, unsigned long,int,int,int,int,void*,void*,void*,void*);
int __stdcall SetWindowTextW(void*,const unsigned short*);
int __stdcall AddFontResourceExW(const unsigned short*,unsigned long,void*);
int __stdcall SetWindowTextA(void*,const char*);
int __stdcall GetWindowTextW(void*,unsigned short*,int);
int __stdcall GetWindowTextA(void*,char*,int);
int __stdcall DestroyWindow(void*);
void* __stdcall CreateCompatibleDC(void*);
void* __stdcall CreateFontW(int,int,int,int,int,unsigned long,unsigned long,unsigned long,unsigned long,unsigned long,unsigned long,unsigned long,unsigned long,const unsigned short*);
void* __stdcall SelectObject(void*,void*);
unsigned long __stdcall GetGlyphIndicesW(void*,const unsigned short*,int,unsigned short*,unsigned long);
int __stdcall GetTextFaceW(void*, int, unsigned short *);
int __stdcall DeleteObject(void*);
int __stdcall DeleteDC(void*);
]]
local function wide(s)
    local result = ffi.new("unsigned short[?]",#s+1)
    for i = 1,#s do result[i-1] = s:byte(i) end
    return result
end
local user, g = ffi.load("user32"), ffi.load("gdi32")
assert(ffi.C.GetACP() == 949)
local edit = user.CreateWindowExW(0,wide("EDIT"),nil,0,0,0,150,30,nil,nil,nil,nil)
assert(edit ~= nil)
local line = "\xC7\xD1\xB1\xDB"
assert(user.SetWindowTextA(edit,line) ~= 0)
local text = ffi.new("unsigned short[16]")
local size = user.GetWindowTextW(edit,text,16)
local decoded = size==2 and text[0]==0xD55C and text[1]==0xAE00
print("x"..arg[1],"ACP",ffi.C.GetACP(),"ANSI EDIT input",decoded,size,text[0],text[1])
local expected = ffi.new("unsigned short[3]",{0xD55C,0xAE00,0})
assert(user.SetWindowTextW(edit,expected) ~= 0)
assert(user.GetWindowTextW(edit,text,16)==2 and text[0]==0xD55C and text[1]==0xAE00)
local out = ffi.new("char[16]")
local encoded = user.GetWindowTextA(edit,out,16)==4 and ffi.string(out)==line
print("ANSI EDIT output",encoded)
user.DestroyWindow(edit)
print("PASS x"..arg[1].." ACP=949 EDIT Unicode round-trip")
local dc = g.CreateCompatibleDC(nil)
assert(dc ~= nil)
assert(g.AddFontResourceExW(wide("Korean.ttf"),16,nil)>0)
local font = g.CreateFontW(-22,0,0,0,400,0,0,0,129,0,0,0,0,wide("Noto Sans KR"))
assert(font ~= nil)
local old = g.SelectObject(dc,font)
local ids = ffi.new("unsigned short[2]")
local face = ffi.new("unsigned short[128]")
local n = g.GetTextFaceW(dc,128,face)
local label = ""
for i=0,n-2 do label = label..string.char(math.min(face[i],127)) end
local count = g.GetGlyphIndicesW(dc,text,2,ids,1)
g.SelectObject(dc,old)
g.DeleteObject(font)
g.DeleteDC(dc)
print("GDI",label,count,ids[0],ids[1])
assert(count==2 and ids[0]>0 and ids[1]>0 and ids[0]<65535 and ids[1]<65535)
print("PASS Hangul glyph coverage")
