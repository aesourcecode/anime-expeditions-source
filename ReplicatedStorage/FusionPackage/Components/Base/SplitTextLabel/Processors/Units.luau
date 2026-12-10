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
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local units = Dependencies.Information.Units
    local stableKeys = scope:StableKeys(units)
    local keywords = scope:KeyOf(Dependencies.Keywords, "Keywords")

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), unitName: string)
        local keywordInfo = (use(keywords) or {})[unitName]
        if keywordInfo and keywordInfo.Type == "Unit Summon" then
            return
        end

        return `${unitName}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)
                local unitStates = scope:UnitProcessor({
                    Asset = unitName
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(unitStates.Name)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = unitStates.Gradient,
                            Keypoints = 4
                        }),
                        GradientRotation = 0,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit)
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return UnitTooltip(scope, {
                                        UnitStates = unitStates,
                                        ShowObtainments = true
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    Actions.PromptObtainments(unitName)
                                end
                            })
                        })
                    })
                }
            end
    end)
end
