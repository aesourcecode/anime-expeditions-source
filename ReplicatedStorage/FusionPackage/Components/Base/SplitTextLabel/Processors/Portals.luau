local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Portals = Dependencies.Information.Portals

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    Image = require(Package.Components.Base.Image),
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local keys = scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        for assetName, assetInfo in Portals.List do
            output[`Portal{assetName}`] = { Asset = assetName }

            if assetInfo.Rarity ~= "Secret" then
                for tier = 1, Portals.MaxTier do
                    output[`Portal{assetName}{tier}`] = {
                        Asset = assetName,
                        Tier = tier
                    }
                end
            end
        end
        return output
    end)

    return scope:ForPairs(keys, function(use, scope: typeof(scope), key: string, data)
        return `${key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local portalStates = scope:PortalProcessor({ Data = data })
                local portalTier = data.Tier
                local hasTier = portalTier ~= nil

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(portalStates.DisplayName)
                            local output = name

                            if hasTier then
                                output = `{output} (Tier {portalTier})`
                            end
                            return Utils.weight(Utils.underline(output), "ExtraBold")
                        end),
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = portalStates.Gradient,
                            Keypoints = 4
                        }),
                        GradientRotation = 0,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local PortalTooltip = require(Package.Components.Tooltips.AssetTooltip.Portal)
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return PortalTooltip(scope, {
                                        PortalStates = portalStates,
                                        AssetStates = portalStates
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    Actions.PromptObtainments(data.Asset)
                                end
                            })
                        })
                    })
                }
            end
    end)
end
