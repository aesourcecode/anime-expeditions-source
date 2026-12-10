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

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Rift metadata can arrive after the obtainment row is mounted.
    local riftKeys = scope:Computed(function(use)
        local keys = {}
        for assetName, assetInfo in use(Dependencies.Assets) or {} do
            if assetInfo.Type == "Rift" then
                keys[assetName] = true
            end
        end
        return keys
    end)

    return scope:ForPairs(riftKeys, function(use, scope: typeof(scope), riftName: string)
        return `$Rift_{riftName}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                -- Use the same asset name, type and description as other asset tooltips.
                local riftStates = scope:AssetInfoProcessor(riftName)
                local displayName = scope:Fallback(riftStates.DisplayName, riftName)

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use)
                            return Utils.weight(Utils.underline(use(displayName)), "ExtraBold")
                        end),
                        TextGradient = riftStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [OnEvent("Activated")] = function()
                                    local destinations = Dependencies.Information.Rifts.ObtainmentGamemodes
                                    local gamemode = destinations and destinations[riftName]
                                    if not gamemode then
                                        return
                                    end

                                    Actions.ViewGamemode(gamemode)
                                    Actions.CloseObtainments()
                                end,

                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return scope:BaseTooltip({
                                        Title = displayName,
                                        Subtitle = riftStates.DisplayType,
                                        Description = riftStates.Description,
                                        SubtitleGradient = riftStates.Gradient,
                                        SubtitleGradientRotation = 90,
                                        Gradient = riftStates.Gradient
                                    })
                                end
                            })
                        })
                    })
                }
            end
    end)
end
