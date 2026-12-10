local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EmoteProcessor = require(Package.Components.Processors.Asset.Emote)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)
local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Properties = EmoteProcessor.Properties & ViewportModel.Properties & {
    EmoteStates: EmoteProcessor.State?,
    PreviewCharacter: Fusion.UsedAs<Model?>?,
    Scale: Fusion.UsedAs<number>?,
    MaxScale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    RarityAuraEnabled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(600, 600),
    Distance = 5.5,
    Scale = 0.1,
    MaxScale = 0.1,
    RarityAuraEnabled = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local emoteStates = props.EmoteStates or scope:EmoteProcessor(props)

    return scope:ViewportModel(Utils.merge(props, {
        Model = props.PreviewCharacter or scope:PlayerModel(Players.LocalPlayer.UserId),
        Animation = emoteStates.Animation,
        Distance = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(props.Distance) or 8
            local scale = use(props.MaxScale) or use(props.Scale)
            return distance * scale
        end),

        Offset = props.Offset,
        ViewportOffset = props.ViewportOffset or emoteStates.ViewportOffset,
        CameraOffset = props.CameraOffset or emoteStates.CameraOffset,
        CameraFOV = props.CameraFOV or emoteStates.CameraFOV,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local scope = scope:innerScope(Fusion, State, Components)

            -- Add Auras
            scope:Hydrate(model) {
                [Children] = scope:RarityAura({
                    Rarity = emoteStates.Rarity,
                    Scale = 1.5,
                    WeldTo = model,
                    Disabled = scope:Not(props.RarityAuraEnabled)
                })
            }
            scope:ScaleVFX(model, props.Scale)

            if props.OnModelCreated then
                props.OnModelCreated(scope, model)
            end
        end
    }))
end
