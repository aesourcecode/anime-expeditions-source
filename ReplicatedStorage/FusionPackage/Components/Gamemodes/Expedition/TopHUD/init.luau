local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ProgressBar = require(Package.Components.Gamemodes.Expedition.ProgressBar),
    GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor),
    PayloadHealth = require(Package.Components.Gamemodes.Expedition.PayloadHealth)
}

type Properties = StyledBlock.Properties & {
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    ZIndex = -10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gamemodeStates = scope:GamemodeProcessor()

    -- Hide waves outside of Defense nodes
    local isWaveVisible = scope:GetState("TopHUD_WaveVisible", true)
    scope:Observer(gamemodeStates.Status):onBind(function()
        isWaveVisible:set(peek(gamemodeStates.Status) == "Defense" or peek(gamemodeStates.Status) == "Elite")
    end)

    -- Mount payload health bar
    scope:PayloadHealth({
        GamemodeStates = gamemodeStates
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:ProgressBar({
                Size = UDim2.fromOffset(800, 10),
                GamemodeStates = gamemodeStates
            })
        }
    }))
end
