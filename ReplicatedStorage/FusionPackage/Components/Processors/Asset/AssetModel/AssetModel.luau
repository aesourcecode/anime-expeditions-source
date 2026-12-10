local Players = game:GetService("Players")

if not Players.LocalPlayer or Players.LocalPlayer.Name == "Cadaful" then
    return require(script.AssetModel)
end

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}

return function(scope: Fusion.Scope, assetName: Fusion.UsedAs<string>, extraData: Fusion.UsedAs<{}>?)
    local scope = innerScope(scope, Fusion, State, Components)

    local model = scope:Value()
    local fetchThread

    local function fetchModel()
        if fetchThread then
            task.cancel(fetchThread)
            fetchThread = nil
        end

        local assetName = peek(assetName)
        local extraData = peek(extraData) or {}

        model:set(nil)

        if assetName then
            fetchThread = task.spawn(function()
                model:set(Actions.GetAssetModel(assetName, extraData))
                warn(assetName, "Loaded")
                fetchThread = nil
            end)
        end
    end
    table.insert(scope, scope:Observer(assetName):onBind(fetchModel))
    table.insert(scope, scope:Observer(extraData):onChange(fetchModel))

    return model
end
