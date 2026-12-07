---@meta menukit

-- Editor definitions for MenuKit (shared right-click menu library).
-- Dependents get autocompletion for the global `menukit` from this file.

---What a menu entry points at. Plain values only; never a game object.
---@alias MenuKitKind "npc"|"scenery"|"grounditem"|"player"|"tile"|"item"|"component"|"any"

---@class MenuKitTarget
---@field kind "npc"|"scenery"|"grounditem"|"player"|"tile"|"item"|"component"|"none"
---@field rawName string? name with the game's colour tags
---@field name string? plain name
---@field uid integer? npc or player id
---@field configID integer? npc or scenery config id
---@field itemID integer? item id (grounditem, item; component when it holds an item)
---@field x integer? tile column
---@field z integer? tile row
---@field fromMinimap boolean? tile only: the click was on the minimap
---@field interfaceID integer? item and component
---@field staticID integer? item and component
---@field dynamicID integer? item and component
---@field categoryID integer? component only
---@field text string? component only: its plain label

---@class MenuKitRule
---@field id string unique within the plugin
---@field on MenuKitKind
---@field label string|fun(target: MenuKitTarget): string? empty or nil means no entry
---@field keys string? exact modifier keys held, for example "shift" or "ctrl+alt"
---@field when (fun(target: MenuKitTarget): boolean?)?
---@field action fun(target: MenuKitTarget)
---@field subject boolean? append the target's name in the game's colour (default true)
---@field per ("subject"|"name")? one entry per target (default) or per distinct name

---@class MenuKitBuild
---@field miniMenu MiniMenu the game's menu being built
local MenuKitBuild = {}

---The first target of that kind in this menu, or nil.
---@param kind MenuKitKind
---@return MenuKitTarget?
function MenuKitBuild:Target(kind) end

---Add an entry that runs `action` when clicked.
---@param label string
---@param action fun(target: MenuKitTarget?)
---@param target MenuKitTarget? handed to `action`
function MenuKitBuild:Add(label, action, target) end

---@class MenuKitHandle
local MenuKitHandle = {}

---@param rule MenuKitRule
function MenuKitHandle:Add(rule) end

---@param id string
function MenuKitHandle:Remove(id) end

---Remove every rule and handler this plugin registered.
function MenuKitHandle:Clear() end

---@param fn (fun(build: MenuKitBuild))? nil removes the handler
function MenuKitHandle:OnBuild(fn) end

---@param fn (fun(targets: MenuKitTarget[]))? nil removes the handler
function MenuKitHandle:OnOpen(fn) end

---@param fn (fun())? nil removes the handler
function MenuKitHandle:OnClose(fn) end

---@param fn (fun(target: MenuKitTarget, verb: string))? nil removes the handler
function MenuKitHandle:OnSelect(fn) end

---@class MenuKitProblem
---@field owner string plugin name
---@field id string rule id, or the handler name
---@field where string "label", "when", "action", "OnBuild", ...
---@field message string
---@field count integer
---@field disabled boolean

---@class MenuKit
---@field version string
local MenuKit = {}

---@param name string the plugin's own name
---@return MenuKitHandle
function MenuKit.For(name) end

---@return MenuKitProblem[]
function MenuKit.Problems() end

---Text without the game's colour tags.
---@param text string
---@return string
function MenuKit.Plain(text) end

---The live NPC a target points at, or nil (not an npc, or it is gone).
---@param target MenuKitTarget
---@return NPCEntity?
function MenuKit.FindNPC(target) end

---@type MenuKit
menukit = nil
