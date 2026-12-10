local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    AugmentPortalPrompt = require(Package.Components.Prompts.AugmentPortal),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal)
}

type Properties = {
    MapStates: QueueDataProcessor.State,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local host = scope:TKeyOf(Dependencies.GameState, { "Host" })
    local portalId = scope:TKeyOf(Shared.GameStates.Parameters, { "PortalID" })
    local portalOwnerUserId = scope:TKeyOf(Shared.GameStates.Parameters, { "PortalOwnerUserId" })
    local _portalData = scope:KeyOf(Dependencies.PortalData, portalId)

    local isHost = scope:IsEqual(host, Players.LocalPlayer)
    local isPortalOwner = scope:IsEqual(portalOwnerUserId, Players.LocalPlayer.UserId)
    local portalStates = scope:PortalProcessor({ AssetType = "Portal", ID = portalId })

    return {
        Buttons = {
            AugmentPortal = scope:Computed(function(use, scope: typeof(scope))
                if
                    use(Shared.IsGameActive)
                    or not use(isHost)
                    or not use(isPortalOwner)
                    or not use(portalStates.HasAsset)
                    or not use(portalStates.IsAugmentable)
                then
                    return
                end

                local function promptAugmentPortal()
                    scope:AugmentPortalPrompt({
                        PortalStates = portalStates
                    })
                end

                return scope:PrimaryButton({
                    Size = UDim2.new(1, 0, 0, 48),
                    Text = "Augment Portal",
                    TextSize = 22,
                    Gradient = Colors.Gradients.TraitReroll,
                    LayoutOrder = 20,

                    [OnEvent("Activated")] = promptAugmentPortal
                })
            end)
        }
    }
end
