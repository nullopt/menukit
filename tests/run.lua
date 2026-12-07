-- Usage (from repo root): lua tests/run.lua
-- src/ is the plugin root; testing/ holds the fake client shared with dependents' tests.
package.path = "tests/?.lua;testing/?.lua;./?.lua;" .. package.path

local FILES = { "test_fake", "test_text", "test_keys", "test_targets", "test_place", "test_registry", "test_build", "test_events", "test_example" }
local passed, failed = 0, 0

for _, file in ipairs(FILES) do
    local ok, suite = pcall(require, file)
    if not ok then
        failed = failed + 1
        print("FAIL " .. file .. " (load): " .. tostring(suite))
    else
        local names = {}
        for name in pairs(suite) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do
            local ok2, err = pcall(suite[name])
            if ok2 then
                passed = passed + 1
                print("PASS " .. file .. "." .. name)
            else
                failed = failed + 1
                print("FAIL " .. file .. "." .. name .. ": " .. tostring(err))
            end
        end
    end
end

print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
