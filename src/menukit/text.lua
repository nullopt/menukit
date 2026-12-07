-- Text helpers. The game wraps names in tags such as <col=ffff00>; these
-- functions strip them for comparing, and rebuild safe text for our own entries.
local Text = {}

local ENTITY = { lt = "<", gt = ">", nbsp = " " }

-- Plain text of a game string: tags removed, <lt> / <gt> / <nbsp> turned into
-- the characters they stand for, and surrounding spaces trimmed.
function Text.Plain(s)
    if type(s) ~= "string" then return "" end
    local out = s:gsub("<([^<>]*)>", function(tag)
        return ENTITY[tag] or ""
    end)
    return (out:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- The first colour given in a <col=...> tag, lower-case, without a 0x prefix.
function Text.Colour(raw)
    if type(raw) ~= "string" then return nil end
    local c = raw:match("<col=([^>]*)>")
    if not c or c == "" then return nil end
    c = c:lower():gsub("^0x", "")
    return c
end

-- Make text safe to place inside a label by hiding the tag brackets.
function Text.Escape(s)
    return (tostring(s):gsub("[<>]", { ["<"] = "<lt>", [">"] = "<gt>" }))
end

-- "Label Subject": the target's name is appended in its original colour when
-- it has one. Targets without a name (tiles, empty space) give just the label.
function Text.WithSubject(label, target)
    local name = target and target.name
    if name == nil or name == "" then return label end
    local hex = Text.Colour(target.rawName)
    if hex then
        return label .. " <col=" .. hex .. ">" .. Text.Escape(name) .. "</col>"
    end
    return label .. " " .. Text.Escape(name)
end

return Text
