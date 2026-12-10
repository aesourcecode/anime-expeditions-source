local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

local function formatTable(t, indent)
    local t = peek(t)
    indent = indent or 0
    local spacing = string.rep("  ", indent)
    local lines = {}

    -- Base case: if not a table, just return the value
    if type(t) ~= "table" then
        return tostring(t)
    end

    table.insert(lines, "{")

    for k, v in pairs(t) do
        local v = peek(v)
        local key = type(k) == "string" and k or "[" .. tostring(k) .. "]"
        local lineStart = spacing .. "  " .. key .. " = "

        if type(v) == "table" then
            -- Join the "key =" and the "{" on the same line
            local innerTable = formatTable(v, indent + 1)
            table.insert(lines, lineStart .. innerTable .. ",")
        else
            -- Format values: wrap strings in quotes
            local value = type(v) == "string" and '"' .. v .. '"' or tostring(v)
            table.insert(lines, lineStart .. value .. ",")
        end
    end

    table.insert(lines, spacing .. "}")

    return table.concat(lines, "\n")
end

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local value = {
                ["1"] = {
                    ["1"] = {
                        Value = 1
                    },
                    ["2"] = {
                        Value = 1
                    }
                },
                ["2"] = {
                    ["1"] = {
                        Value = 1
                    },
                    ["2"] = {
                        Value = {
                            Test = true,
                            Yes = 1
                        }
                    }
                }
            }

            local state, updateState, updatePath = scope:ImportState(value)
            local nestedValue1 = scope:KeyOf(state, "1", "1", "Value")
            local nestedValue2 = scope:KeyOf(state, "2", "2", "Value")

            scope:Observer(nestedValue1):onBind(function()
                warn(peek(nestedValue1))
            end)
            scope:Observer(nestedValue2):onBind(function()
                warn(peek(nestedValue2))
            end)
            scope:Observer(state):onBind(function()
                warn(peek(state))
            end)

            table.insert(
                scope,
                task.spawn(function()
                    while true do
                        task.wait(1)

                        value["1"]["1"].Value += 1
                        updatePath({ "1", "1", "Value" }, value)

                        -- if value["1"]["3"] then value["1"]["3"] = nil else
                        -- value["1"]["3"] = 1 end updateState(value)
                        -- print(`\n{formatTable(state)}`)
                    end
                end)
            )
        end)
    )

    return function()
        scope:doCleanup()
    end
end
