local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    ItemTooltip = require(script.Parent),
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    QuestDataProcessor = QuestDataProcessor
}

export type Properties = BaseTooltip.Properties & {
    ItemStates: ItemProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    QuestStates: QuestDataProcessor.State?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)
    local questStates = props.QuestStates
        or scope:QuestDataProcessor({
            Category = "IneptStone",
            Quest = "Charge"
        })
    local elements = scope:Computed(function(use)
        local output = {}
        for element, objective in use(questStates.Objectives) or {} do
            if objective.Type == "IneptStoneElement" and (objective.Goal or 0) > 0 then
                table.insert(output, element)
            end
        end
        local objectives = use(questStates.Objectives)
        table.sort(output, function(a, b)
            local aOrder, bOrder = objectives[a].LayoutOrder or 0, objectives[b].LayoutOrder or 0
            return if aOrder == bOrder then a < b else aOrder < bOrder
        end)
        return output
    end)
    local totalProgress = scope:Computed(function(use)
        local progress = use(questStates.ObjectiveProgress) or {}
        local objectives = use(questStates.Objectives) or {}
        local sum, total = 0, 0
        for _, element in use(elements) do
            local goal = objectives[element].Goal
            sum += math.clamp(progress[element] or 0, 0, goal)
            total += goal
        end
        return if total > 0 then math.round(sum / total * 100) else 0
    end)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = scope:Switch(itemStates.AssetGradient)({
        Default = itemStates.AssetGradient,
        [Colors.Gradients.SolidWhite] = itemStates.Gradient
    })

    return scope:ItemTooltip(Utils.merge(props, {
        ItemStates = itemStates,
        HidePreview = true,
        Size = UDim2.fromOffset(560, 0),
        Title = itemStates.Name,
        Subtitle = itemStates.DisplaySubType,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = gradient
        }),
        Description = itemStates.Description,
        Gradient = gradient,

        PreviewContent = scope:AssetIcon({
            Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
            AssetStates = itemStates,
            Text = scope:Output(string.format, "%d%%", totalProgress),
            ImageTransparency = scope:Lerp(1, 0, intro),
            Shining = true,

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.4, 0),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Rotation = 90
            }
        }),
        Content = {
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use)
                    return if use(questStates.Claimed)
                        then "Transformed into a Philosopher's Stone"
                        else "Elemental Charge:"
                end),
                TextWrapped = true,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = gradient
                }),
                GradientRotation = 0,
                TextSize = 18,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 50
            }),
            scope:ForPairs(elements, function(use, scope: typeof(scope), index: number, element: string)
                local elementInfo = Dependencies.Information.Elements.ElementData[element] or {}
                local goal = scope:TKeyOf(questStates.Objectives, { element, "Goal" }, 0)
                local charge = scope:Computed(function(use)
                    return math.clamp((use(questStates.ObjectiveProgress) or {})[element] or 0, 0, use(goal))
                end)

                return index,
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 50 + index,

                        [Children] = {
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = element,
                                        TextSize = 20,
                                        TextGradient = elementInfo.Gradient,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        TextXAlignment = Enum.TextXAlignment.Left
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use)
                                            local charge = use(charge)
                                            local required = use(goal)
                                            local percent = if required > 0
                                                then math.round(charge / required * 100)
                                                else 0
                                            return `{charge} / {required} {Utils.transparency(`({percent}%)`, 0.5)}`
                                        end),
                                        TextSize = 20,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextXAlignment = Enum.TextXAlignment.Right
                                    })
                                }
                            }),
                            scope:Bar({
                                Size = UDim2.new(1, 0, 0, 12),
                                Progress = scope:Computed(function(use)
                                    local charge = use(charge)
                                    local required = use(goal)
                                    return if required > 0 then charge / required else 0
                                end),
                                Gradient = elementInfo.Gradient,
                                LayoutOrder = 10
                            })
                        }
                    })
            end)
        }
    }))
end
