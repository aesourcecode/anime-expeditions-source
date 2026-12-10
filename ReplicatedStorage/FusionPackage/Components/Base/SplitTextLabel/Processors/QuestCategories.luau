local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local categoryKeys = scope:Computed(function(use, scope: typeof(scope))
        local Quests = use(Dependencies.Quests) or {}
        local categories = Quests.Quests or {}
        local output = {}

        for category, quests in categories do
            output[category] = true
        end
        return output
    end)
    local stableKeys = scope:StableKeys(categoryKeys)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), category: string)
        return `$QuestCategory_{category}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local categoryStates = scope:QuestCategoryProcessor({
                    Category = category
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(categoryStates.DisplayName)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = categoryStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [OnEvent("Activated")] = function()
                                    Actions.ViewQuestCategory(peek(category))
                                    Actions.CloseObtainments()
                                end
                            })
                        })
                    })
                }
            end
    end)
end
