local ffi = require("ffi")
ffi.cdef[[
unsigned int __stdcall GetACP(void);
unsigned long __stdcall GetThreadLocale(void);
int ls_begin(void);
int ls_end(void);
int ls_decode(const char *, int, unsigned short *, int);
int ls_encode(const unsigned short *, int, char *, int);
]]
local k = ffi.C
local initial = k.GetThreadLocale()
local before = k.GetACP()
assert(ffi.abi("64bit") and before == tonumber(arg[1]))
local lib = ffi.load(arg[2])
local raw = "\xc7\xd1\xb1\xdb"
local wide = ffi.new("unsigned short[3]")
local buf = ffi.new("char[4]")
assert(lib.ls_begin() == 1)
local during = k.GetACP()
assert(k.GetThreadLocale() == 0x412)
assert(lib.ls_decode(raw,4,wide,1) == -1)
assert(lib.ls_decode(raw,4,wide,3) == 2)
assert(wide[0] == 0xd55c and wide[1] == 0xae00)
assert(lib.ls_encode(wide,2,buf,4) == 4 and ffi.string(buf,4) == raw)
assert(lib.ls_end() == 1 and k.GetThreadLocale() == initial)
print("stock-msys x64 GetACP",before,during,k.GetACP(),"process949",during == 949)
assert(k.GetACP() == before and lib.ls_decode(raw,4,wide,3) == -1)
