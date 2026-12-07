-- Modifier keys (Shift, Ctrl, Alt). A rule may ask for an exact combination
-- to be held while the menu is built; nothing else about the keyboard is read.
local Keys = {}

local NAMES = { shift = true, ctrl = true, alt = true }

-- Turn text such as "shift + ctrl" into { shift=, ctrl=, alt= }, or nil and a message.
function Keys.Parse(spec)
    local set = { shift = false, ctrl = false, alt = false }
    if type(spec) ~= "string" or spec:match("^%s*$") then
        return nil, "keys must not be empty"
    end
    for token in (spec .. "+"):gmatch("([^+]*)%+") do
        local t = token:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if not NAMES[t] then return nil, "unknown key '" .. t .. "'" end
        if set[t] then return nil, "key '" .. t .. "' given twice" end
        set[t] = true
    end
    return set
end

local function read(name)
    local ok, v = pcall(function() return Keyboard[name]() end)
    return ok and v == true
end

-- Which modifiers are down right now. All false when the keyboard is not
-- available or the game is using it (for example while typing in a text box).
function Keys.Held()
    local held = { shift = false, ctrl = false, alt = false }
    local okA, avail = pcall(function() return Keyboard.IsAvailable() end)
    if not (okA and avail) then return held end
    local okB, blocked = pcall(function() return Keyboard.IsBlocked() end)
    if not okB or blocked then return held end
    held.shift = read("IsShiftDown")
    held.ctrl = read("IsControlDown")
    held.alt = read("IsAltDown")
    return held
end

-- A rule with no key requirement always matches; otherwise the held keys
-- must be exactly the required ones.
function Keys.Matches(required, held)
    if required == nil then return true end
    return required.shift == held.shift and required.ctrl == held.ctrl and required.alt == held.alt
end

return Keys
