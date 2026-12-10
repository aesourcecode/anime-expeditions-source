local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    AssetFolder = require(Package.Components.Processors.Asset.AssetFolder)
}

type Properties = {
    FishingRod: Fusion.UsedAs<string>?,
    FillColor: Fusion.UsedAs<Color3>?,
    OutlineColor: Fusion.UsedAs<Color3>?,
    FillTransparency: Fusion.UsedAs<number>?,
    OutlineTransparency: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    FillColor = Colors.White,
    OutlineColor = Colors.White,
    FillTransparency = 1,
    OutlineTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local playerModel = scope:PlayerModel()
    local rodAssets = scope:AssetFolder(props.FishingRod)
    local _osClock = scope:OsClock(false)

    return scope:Computed(function(use, scope: typeof(scope))
        local playerModel = use(playerModel)
        local rodAssets = use(rodAssets)
        local fishingRod = use(props.FishingRod)
        if not playerModel or not rodAssets or not fishingRod then
            return
        end

        local playerModel = playerModel:Clone()
        table.insert(scope, playerModel)
        local rodModel = rodAssets:FindFirstChild("Rod")
        if not rodModel then
            return
        end

        local equippedModel =
            Dependencies.ItemUtils:EquipModelToCharacter(playerModel, rodModel, { Asset = fishingRod })
        table.insert(scope, equippedModel)

        scope:New "Highlight" {
            Adornee = equippedModel,
            FillColor = props.FillColor,
            FillTransparency = props.FillTransparency,
            OutlineColor = props.OutlineColor,
            OutlineTransparency = props.OutlineTransparency,
            Parent = equippedModel
        }

        local idleAnimation = rodModel and rodModel:FindFirstChild("Idle", true)
        if idleAnimation then
            -- ThrottledModel starts this idle on the displayed clone. AnimationTracks
            -- played on this intermediate source are not inherited by Clone().
            local animations = playerModel:FindFirstChild("Animations")
            if not animations then
                animations = Instance.new("Folder")
                animations.Name = "Animations"
                animations.Parent = playerModel
            end
            local previousIdle = animations:FindFirstChild("Idle")
            if previousIdle then
                previousIdle:Destroy()
            end
            local previewIdle = idleAnimation:Clone()
            previewIdle.Name = "Idle"
            previewIdle.Parent = animations
        end
        return playerModel
    end)
end
