-- MenuKit: shared right-click menu library. Other plugins call these functions;
-- this plugin only ever runs Lua functions and never sends anything to the server.
local Registry = require("menukit/registry")
local Text = require("menukit/text")

return {
    version = "1.0.0",
    For = Registry.For,
    Problems = Registry.Problems,
    Plain = Text.Plain,
}
