-- The list of every plugin's menu rules. All plugins that use MenuKit share this
-- one copy, so this is where each plugin's rules and handlers are kept. A plugin
-- only ever edits its own entry here, through the handle it gets from For().
-- Rules are checked when they are added, and a rule or handler that keeps
-- failing is switched off (and reported) so one bad plugin cannot break the menu.
local Keys = require("menukit/keys")

local Registry = {}

local ON_KINDS = { npc = true, scenery = true, grounditem = true, player = true,
                   tile = true, item = true, component = true, any = true }
local HANDLERS = { OnBuild = "onBuild", OnOpen = "onOpen", OnClose = "onClose", OnSelect = "onSelect" }

local owners = {}      -- plugin name -> its active handle
local listener = nil   -- told whenever something changes (set by the build code)

local function changed()
    if listener then pcall(listener) end
end

-- Write a line to the client's log (or the console when there is no log).
function Registry.Report(text)
    if type(log) == "function" then log(text) else print(text) end
end

function Registry.OnChange(fn)
    listener = fn
end

local Handle = {}
Handle.__index = Handle

-- A plugin that registered again gets a new handle; the old one does nothing.
-- Say so once per old handle, the first time it is used.
local function usable(h)
    if h.active then return true end
    if not h.warned then
        h.warned = true
        Registry.Report("menukit: " .. h.name .. " was registered again; ignoring a call on the old handle")
    end
    return false
end

function Registry.For(name)
    if type(name) ~= "string" or name == "" then
        error("menukit: For needs the plugin's name", 2)
    end
    local old = owners[name]
    if old then
        -- Drop everything the old handle held.
        old.active = false
        old.rules = {}
        old.onBuild, old.onOpen, old.onClose, old.onSelect = nil, nil, nil, nil
        old.handlerErrors = {}
    end
    local h = setmetatable({
        name = name, active = true, rules = {}, handlerErrors = {}, warned = false,
    }, Handle)
    owners[name] = h
    changed()
    return h
end

function Handle:Add(rule)
    if not usable(self) then return end
    if type(rule) ~= "table" then error("menukit: Add needs a table", 2) end
    local id = rule.id
    if type(id) ~= "string" or id == "" then
        error("menukit: Add: 'id' must be a non-empty string", 2)
    end
    for _, r in ipairs(self.rules) do
        if r.id == id then error("menukit: Add: id '" .. id .. "' is already used by this plugin", 2) end
    end
    if not ON_KINDS[rule.on] then
        error("menukit: Add: 'on' must be one of npc, scenery, grounditem, player, tile, item, component, any", 2)
    end
    if type(rule.label) ~= "string" and type(rule.label) ~= "function" then
        error("menukit: Add: 'label' must be a string or a function", 2)
    end
    if type(rule.action) ~= "function" then error("menukit: Add: 'action' must be a function", 2) end
    if rule.when ~= nil and type(rule.when) ~= "function" then
        error("menukit: Add: 'when' must be a function", 2)
    end
    local per = rule.per
    if per == nil then per = "subject" end
    if per ~= "subject" and per ~= "name" then error("menukit: Add: 'per' must be \"subject\" or \"name\"", 2) end
    local subject = rule.subject
    if subject == nil then subject = true end
    if type(subject) ~= "boolean" then error("menukit: Add: 'subject' must be true or false", 2) end
    local keys = nil
    if rule.keys ~= nil then
        local set, err = Keys.Parse(rule.keys)
        if not set then error("menukit: Add: keys: " .. err, 2) end
        keys = set
    end
    self.rules[#self.rules + 1] = {
        id = id, on = rule.on, label = rule.label, keys = keys, when = rule.when,
        action = rule.action, subject = subject, per = per, errors = {}, disabled = false,
    }
    changed()
end

function Handle:Remove(id)
    if not usable(self) then return end
    for i, r in ipairs(self.rules) do
        if r.id == id then
            table.remove(self.rules, i)
            changed()
            return
        end
    end
end

function Handle:Clear()
    if not usable(self) then return end
    self.rules = {}
    self.onBuild, self.onOpen, self.onClose, self.onSelect = nil, nil, nil, nil
    self.handlerErrors = {}
    changed()
end

for method, field in pairs(HANDLERS) do
    Handle[method] = function(self, fn)
        if not usable(self) then return end
        if fn ~= nil and type(fn) ~= "function" then
            error("menukit: " .. method .. " needs a function or nil", 2)
        end
        self[field] = fn
        self.handlerErrors[method] = nil -- a fresh handler starts with a clean record
        changed()
    end
end

-- Active handles, sorted by plugin name.
function Registry.Owners()
    local list = {}
    for _, h in pairs(owners) do list[#list + 1] = h end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- Count one error for (id, where). Returns true when this error switched it off.
function Registry.Fail(handle, id, where, err)
    -- The error may be any value; turning it into text must never throw.
    local okS, s = pcall(tostring, err)
    local msg = (okS and type(s) == "string") and s or "(unprintable error)"
    if not handle or not handle.active then return false end
    local record
    local isHandler = HANDLERS[id] ~= nil
    if isHandler then
        record = handle.handlerErrors[id]
        if not record then
            record = { where = where, count = 0, message = msg, disabled = false }
            handle.handlerErrors[id] = record
        end
    else
        local rule
        for _, r in ipairs(handle.rules) do
            if r.id == id then rule = r break end
        end
        if not rule then return false end
        record = rule.errors[where]
        if not record then
            record = { count = 0, message = msg, disabled = false }
            rule.errors[where] = record
        end
        record.rule = rule
    end
    record.count = record.count + 1
    if record.count == 1 then
        Registry.Report("menukit: " .. handle.name .. "/" .. id .. " " .. where .. " failed: " .. msg)
    end
    local limit = (where == "action") and 1 or 3
    if record.count >= limit and not record.disabled then
        record.disabled = true
        if isHandler then
            handle[HANDLERS[id]] = nil
        else
            record.rule.disabled = true
        end
        return true
    end
    return false
end

-- A copy of every recorded error, for a plugin or a person to look at.
function Registry.Problems()
    local out = {}
    for _, h in pairs(owners) do
        for _, r in ipairs(h.rules) do
            for where, rec in pairs(r.errors) do
                out[#out + 1] = { owner = h.name, id = r.id, where = where, message = rec.message,
                                  count = rec.count, disabled = rec.disabled }
            end
        end
        for id, rec in pairs(h.handlerErrors) do
            out[#out + 1] = { owner = h.name, id = id, where = rec.where, message = rec.message,
                              count = rec.count, disabled = rec.disabled }
        end
    end
    table.sort(out, function(a, b)
        if a.owner ~= b.owner then return a.owner < b.owner end
        if a.id ~= b.id then return a.id < b.id end
        return a.where < b.where
    end)
    return out
end

return Registry
