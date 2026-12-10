--!nolint LocalUnused
--!nolint LocalShadow

--[[
    When applied to an ImageLabel, outputs a boolean Value representing whether
    or not the ImageLabel's content has loaded or not.
]]

local Fusion = require("@packages/Fusion")
local Value = Fusion.Value
local xtypeof = Fusion.xtypeof
local innerScope = Fusion.innerScope
local doCleanup = Fusion.doCleanup
local peek = Fusion.peek

return {
    type = "SpecialKey",
    kind = "IsLoaded",
    stage = "observer",
    apply = function(self: Fusion.SpecialKey, scope: Fusion.Scope, output: Fusion.Value<boolean>, applyTo: Instance)
        if not applyTo:IsA("ImageLabel") then
            return
        end
        local thread: thread?

        local function update()
            if thread then
                task.cancel(thread)
                thread = nil
            end

            thread = task.delay(0, function()
                output:set(applyTo.IsLoaded)

                if not applyTo.IsLoaded then
                    thread = task.spawn(function()
                        repeat
                            task.wait()
                        until applyTo.IsLoaded

                        output:set(applyTo.IsLoaded)
                        thread = nil
                    end)
                end
            end)
        end
        update()

        table.insert(scope, applyTo:GetPropertyChangedSignal("Image"):Connect(update))
        table.insert(scope, function()
            if thread then
                task.cancel(thread)
                thread = nil
            end
        end)
    end
}
