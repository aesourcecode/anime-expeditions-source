local Lighting = game:GetService("Lighting")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State)
    local toRevert = {}

    local function checkDescendant(descendant: Instance)
        if not descendant:IsA("DepthOfFieldEffect") then
            return
        end
        if descendant:HasTag("Whitelisted") then
            return
        end

        if descendant.Enabled then
            -- print(debug.traceback("here"), 10)
            descendant.Enabled = false
            toRevert[descendant] = true
        end
        table.insert(
            scope,
            descendant:GetPropertyChangedSignal("Enabled"):Connect(function()
                -- print(debug.traceback("here"), 10)
                if descendant.Enabled then
                    descendant.Enabled = false
                    toRevert[descendant] = true
                end
            end)
        )
    end
    for _, descendant: Instance in Lighting:GetDescendants() do
        checkDescendant(descendant)
    end
    Lighting.DescendantAdded:Connect(checkDescendant)

    table.insert(scope, function()
        for effect in toRevert do
            effect.Enabled = true
        end
        table.clear(toRevert)
    end)

    return scope
end
