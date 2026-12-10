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
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local input = {}
    for assetName, assetInfo in Dependencies.Information.Items do
        input[`${assetName}`] = assetName
        input[`$Item_{assetName}`] = assetName
    end

    return scope:ForPairs(input, function(use, scope: typeof(scope), textInput: string, itemName: string)
        return textInput,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)
                local itemStates = scope:ItemProcessor({
                    Asset = itemName
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(itemStates.Name)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = itemStates.Gradient,
                            Keypoints = 4
                        }),
                        GradientRotation = 0,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local ItemTooltip = require(Package.Components.Tooltips.AssetTooltip.Item)
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return ItemTooltip(scope, {
                                        ItemStates = itemStates
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    Actions.PromptObtainments(itemName)
                                end
                            })
                        })
                    })
                }
            end
    end)
end
