local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local Components = {
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    PlayerModel = require(Package.Components.Processors.PlayerModel)
}

export type Properties = ModelDisplay.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?
}
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local assetStates = scope:EmoteProcessor(props)
    local playerModel = scope:PlayerModel(Players.LocalPlayer.UserId)

    return scope:ModelDisplay(Utils.merge(
        props,
        {
            Size = UDim2.fromScale(1.6, 1.6),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Model = playerModel,
            ModelOffset = assetStates.ViewportOffset,
            Animation = assetStates.Animation
        } :: Properties
    ))
end
