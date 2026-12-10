local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope, player: Fusion.UsedAs<Player>, groupId: Fusion.UsedAs<number>)
    local scope = innerScope(scope, Fusion, State)

    local output = scope:Value()
    local thread

    local function update()
        if thread then
            task.cancel(thread)
            thread = nil
        end

        local player = peek(player)
        local groupId = peek(groupId)
        output:set()

        if typeof(groupId) ~= "number" then
            return
        end
        if typeof(player) ~= "Instance" or not player:IsA("Player") then
            return
        end

        thread = task.spawn(function()
            local success, result = Dependencies.Information:GetHighestRankInGroupAsync(player, groupId)

            if success then
                output:set(result)
            else
                warn(result)
            end
            thread = nil
        end)
    end
    scope:Observer(player):onBind(update)
    scope:Observer(groupId):onChange(update)

    table.insert(scope, function()
        if thread then
            task.cancel(thread)
            thread = nil
        end
    end)

    return output
end
