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
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local questKeys = scope:Computed(function(use, scope: typeof(scope))
        local Quests = use(Dependencies.Quests) or {}
        local categories = Quests.Quests or {}
        local output = {}

        for questCategory, quests in categories do
            for questId in quests do
                output[questCategory .. questId] = {
                    Quest = questId,
                    Category = questCategory
                }
            end
        end
        return output
    end)
    local stableKeys = scope:StableKeys(questKeys)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), key: string)
        return `${key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local info = scope:KeyOf(questKeys, key)
                local quest = scope:KeyOf(info, "Quest")
                local category = scope:KeyOf(info, "Category")

                local questStates = scope:QuestDataProcessor({
                    Quest = quest,
                    Category = category
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(questStates.DisplayName)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = questStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [OnEvent("Activated")] = function()
                                    Actions.ViewQuest(peek(category), peek(quest))
                                    Actions.CloseObtainments()
                                end
                            })
                        })
                    })
                }
            end
    end)
end
