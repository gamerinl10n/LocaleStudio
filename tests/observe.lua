local ffi = require("ffi")
ffi.cdef[[
unsigned int __stdcall GetACP(void);
unsigned int __stdcall GetSystemDefaultLCID(void);
int __stdcall MultiByteToWideChar(unsigned int, unsigned long, const char *, int, unsigned short *, int);
int __stdcall WideCharToMultiByte(unsigned int, unsigned long, const unsigned short *, int, char *, int, const char *, int *);
]]
local k = ffi.C
local page = k.GetACP()
local bits = ffi.sizeof("void*")*8
print("LuaJIT x"..bits.." ACP="..page.." LCID="..k.GetSystemDefaultLCID())
assert(bits == tonumber(arg[1]))
assert(page == tonumber(arg[2]))
assert(k.GetSystemDefaultLCID() == tonumber(arg[4]))
local input = assert(io.open(arg[3], "rb"))
local bytes = input:read("*a")
input:close()
local wide = ffi.new("unsigned short[32]")
local n = k.MultiByteToWideChar(0, 8, bytes, #bytes, wide, 32)
assert(n == 2)
if page == 949 then
    assert(wide[0] == 0xD55C and wide[1] == 0xAE00)
else
    assert(wide[0] == 0x4E2D and wide[1] == 0x6587)
end
local out = ffi.new("char[64]")
local count = k.WideCharToMultiByte(0, 0, wide, n, out, 64, nil, nil)
assert(ffi.string(out, count) == bytes)
print("PASS CP_ACP native input and output "..page)
