-- The build pass: what MenuKit does each time the game is about to show a right-click menu.
--
-- In plain words: MenuKit is the only plugin that listens for "the menu is ready". It looks
-- at the menu once, then runs every plugin's rules in a fixed order (plugin name, then the
-- order the rules were added) and adds their entries directly above "Cancel". Every entry
-- only runs a Lua function of the plugin that asked for it; nothing is sent to the server.
--
-- Idle fast path: the menu is built many times a second while the player just moves the
-- mouse around. If no rule could apply right now (wrong modifier keys held, or no rules at
-- all) and nobody has an OnBuild handler, we return before reading a single menu entry, so
-- MenuKit costs nothing when it has nothing to do.
local Registry = require("menukit/registry")
local Keys = require("menukit/keys")
local Targets = require("menukit/targets")
local Text = require("menukit/text")
local Place = require("menukit/place")

local Build = {}

local MAX_SUBJECTS = 3 -- a rule adds at most this many entries per menu (crowds stay readable)

local last = {} -- final text -> list of records added by the most recent build that added entries
local lastRun = nil -- the record of the entry chosen most recently, until the events code takes it

-- What a clicked entry does. The entry was added by a rule (or by OnBuild); it runs that
-- plugin's own function, and only if the plugin still has it registered.
local function runAction(record)
    -- The client reports the choice (MiniMenuEntrySelected) right after this runs; remembering the
    -- exact record lets that report name the right target when several lines share the same text.
    lastRun = record
    local h, rule = record.handle, record.rule
    if not h or not h.active then return end
    if record.fromOnBuild then
        local ok, err = pcall(rule.action, record.target)
        if not ok then Registry.Fail(h, "OnBuild", "action", err) end
        return
    end
    if rule.disabled then return end
    local present = false
    for _, r in ipairs(h.rules) do
        if r == rule then present = true break end
    end
    if not present then return end
    local ok, err = pcall(rule.action, record.target)
    if not ok then Registry.Fail(h, rule.id, "action", err) end
end

local function remember(text, record)
    local list = last[text]
    if not list then list = {}; last[text] = list end
    list[#list + 1] = record
end

-- The targets a rule applies to in this menu (at most MAX_SUBJECTS).
local function subjectsFor(rule, scan)
    local pool
    if rule.on == "any" then
        pool = { scan.any }
    else
        pool = scan.byKind[rule.on]
    end
    local out = {}
    if not pool then return out end
    local seenName = {}
    for _, s in ipairs(pool) do
        local keep = true
        if rule.per == "name" then
            local name = s.name or s.text or ""
            if seenName[name] then keep = false end
            seenName[name] = true
        end
        if keep then
            out[#out + 1] = s
            if #out >= MAX_SUBJECTS then break end
        end
    end
    return out
end

local function runRule(h, rule, scan, session)
    for _, subject in ipairs(subjectsFor(rule, scan)) do
        if rule.disabled then return end -- switched off by an earlier subject's failure
        local t = Targets.Copy(subject)
        local show = true
        if rule.when then
            local ok, res = pcall(rule.when, t)
            if not ok then
                Registry.Fail(h, rule.id, "when", res)
                show = false
            elseif not res then
                show = false
            end
        end
        local base
        if show then
            if type(rule.label) == "string" then
                base = rule.label
            else
                local ok, res = pcall(rule.label, t)
                if not ok then
                    Registry.Fail(h, rule.id, "label", res)
                elseif type(res) ~= "string" then
                    if res ~= nil then Registry.Fail(h, rule.id, "label", "label must return a string") end
                else
                    base = res
                end
            end
            if base == "" then base = nil end
        end
        if base then
            local final = rule.subject and Text.WithSubject(base, t) or base
            local record = { handle = h, rule = rule, target = t, verb = Text.Plain(base), text = final }
            if session:Add(final, runAction, record) then remember(final, record) end
        end
    end
end

local function runOnBuild(h, onBuild, scan, miniMenu, session)
    local build = { miniMenu = miniMenu }
    function build:Target(kind)
        local t
        if kind == "any" then t = scan.any
        else
            local list = scan.byKind[kind]
            t = list and list[1]
        end
        return t and Targets.Copy(t) or nil
    end
    function build:Add(label, action, target)
        if type(label) ~= "string" or label == "" then error("menukit: Add: label must be a non-empty string", 2) end
        if type(action) ~= "function" then error("menukit: Add: action must be a function", 2) end
        local record = { handle = h, rule = { id = "OnBuild", action = action }, fromOnBuild = true,
                         target = target, verb = Text.Plain(label), text = label }
        if session:Add(label, runAction, record) then remember(label, record) end
    end
    local ok, err = pcall(onBuild, build)
    if not ok then Registry.Fail(h, "OnBuild", "OnBuild", err) end
end

function Build.Run(miniMenu)
    local owners = Registry.Owners() -- snapshot: changes made during this build apply to the next one
    local held = Keys.Held()
    local plan, any = {}, false
    for _, h in ipairs(owners) do
        local cands = {}
        for _, rule in ipairs(h.rules) do -- candidates are copied here so a plugin editing its rules mid-build cannot disturb the loop
            if not rule.disabled and Keys.Matches(rule.keys, held) then cands[#cands + 1] = rule end
        end
        plan[#plan + 1] = { handle = h, rules = cands, onBuild = h.onBuild }
        if #cands > 0 or h.onBuild then any = true end
    end
    if not any then return end

    local scan = Targets.Scan(miniMenu.entries)
    local session = Place.Begin(miniMenu)
    last = {}
    for _, p in ipairs(plan) do
        local h = p.handle
        for _, rule in ipairs(p.rules) do
            if not rule.disabled then runRule(h, rule, scan, session) end
        end
        if p.onBuild then runOnBuild(h, p.onBuild, scan, miniMenu, session) end
    end
end

-- Entries added by the most recent build that added any: final text -> list of records.
function Build.Last()
    return last
end

-- The record of the entry whose action ran most recently, or nil. Taking it clears it, so it is
-- used for one selection at most and never leaks into a later one.
function Build.TakeLastRun()
    local r = lastRun
    lastRun = nil
    return r
end

return Build
