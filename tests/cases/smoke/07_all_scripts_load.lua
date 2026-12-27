-- Every Lua script under game/scripts must compile with Lua 5.2.
local pipe = assert(io.popen("find game/scripts -type f -name '*.lua' | sort"))
local files = {}
for line in pipe:lines() do
    files[#files + 1] = line
end
local ok = pipe:close()
assert(ok, "could not list Lua scripts")

assert(#files >= 38, "expected at least 38 Lua scripts, found " .. #files)
for _, path in ipairs(files) do
    local chunk, err = loadfile(path)
    assert(chunk, "syntax error in " .. path .. ": " .. tostring(err))
end

print("All scripts load: " .. #files .. " Lua files compiled")
