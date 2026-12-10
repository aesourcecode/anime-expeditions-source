local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local NotificationIcon = require(Package.Components.Icons.Notification)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

type Properties = ThemedBlock.Properties & {
    EventStates: EventProcessor.State,
    HideQuests: Fusion.UsedAs<boolean>?,
    HiddenActions: { [string]: Fusion.UsedAs<boolean> }?,
    ButtonProps: { [string]: PrimaryButton.Properties }?,
    ButtonTextSize: Fusion.UsedAs<number>?,
    OnAction: ((string, () -> ()) -> ())?,
    PaddingTop: Fusion.UsedAs<UDim>?,
    PaddingBottom: Fusion.UsedAs<UDim>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    ButtonSize: Fusion.UsedAs<UDim2>?,
    ButtonTheme: Fusion.UsedAs<string>?,
    ButtonComponent: typeof(PrimaryButton),
    NotificationIconComponent: typeof(NotificationIcon)
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    ButtonSize = UDim2.fromOffset(280, 64),
    ButtonTextSize = 24,
    ButtonProps = {},
    HiddenActions = {},
    ButtonComponent = Components.PrimaryButton,
    NotificationIconComponent = Components.NotificationIcon,
    CornerRadius = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates: EventProcessor.State = props.EventStates
    local isClaimAllAllowed = scope:KeyOf(eventStates.Info, "ClaimAllAllowed")

    -- Callbacks
    local function createButton(buttonScope: Fusion.Scope, key: string, buttonProps)
        local overrides = props.ButtonProps[key] or {}
        local buttonProps = Utils.merge(buttonProps, overrides)
        local onActivated = buttonProps[OnEvent("Activated")]

        buttonProps.Name = buttonProps.Name or "EventAction_" .. key
        if props.OnAction and onActivated then
            buttonProps[OnEvent("Activated")] = function()
                props.OnAction(key, onActivated)
            end
        end

        return props.ButtonComponent(buttonScope, buttonProps)
    end

    return scope:ThemedBlock(Utils.merge(props, {
        Gradient = props.Gradient or eventStates.ActiveGradient,
        Theme = props.Theme or eventStates.Frame,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = props.PaddingTop,
                PaddingBottom = props.PaddingBottom,
                PaddingLeft = props.PaddingLeft,
                PaddingRight = props.PaddingRight
            },
            Event = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasMenu) and not use(props.HiddenActions.Event) then
                    return createButton(scope, "Event", {
                        Size = props.ButtonSize,
                        Text = "View Event",
                        TextSize = props.ButtonTextSize,
                        Theme = props.ButtonTheme,
                        Gradient = eventStates.ActiveGradient,
                        Disabled = eventStates.IsInactive,
                        LayoutOrder = 210,

                        [OnEvent("Activated")] = Actions.PromptEventMenu
                    })
                end
            end),
            Stages = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasStages) and not use(props.HiddenActions.Stages) then
                    return createButton(scope, "Stages", {
                        Size = props.ButtonSize,
                        Text = "Enter Gamemode",
                        TextSize = props.ButtonTextSize,
                        Theme = props.ButtonTheme,
                        Gradient = eventStates.ActiveGradient,
                        Disabled = eventStates.IsInactive,
                        LayoutOrder = scope:Switch(props.HorizontalAlignment)({
                            Default = 200,
                            [Enum.HorizontalAlignment.Center] = 100
                        }),

                        [OnEvent("Activated")] = function()
                            Actions.PromptEventStages()
                        end
                    })
                end
            end),
            Shop = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasShop) and not use(props.HiddenActions.Shop) then
                    return createButton(scope, "Shop", {
                        Size = props.ButtonSize,
                        Text = "Event Shop",
                        TextSize = props.ButtonTextSize,
                        Theme = props.ButtonTheme,
                        Gradient = Colors.Gradients.Purple,
                        Disabled = scope:Not(eventStates.HasStarted),
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = Actions.PromptEventShop
                    })
                end
            end),
            Banner = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasBanner) and not use(props.HiddenActions.Banner) then
                    return createButton(scope, "Banner", {
                        Size = props.ButtonSize,
                        Text = "Event Banner",
                        TextSize = props.ButtonTextSize,
                        Theme = props.ButtonTheme,
                        Gradient = Colors.Gradients.Yellow,
                        Disabled = scope:Or(eventStates.IsInactive, Shared.IsInGame),
                        LayoutOrder = 15,

                        [OnEvent("Activated")] = function()
                            Actions.TeleportToArea("Summon")
                        end
                    })
                end
            end),
            Quests = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasQuests) and not use(props.HideQuests) and not use(props.HiddenActions.Quests) then
                    local categoryStates = scope:QuestCategoryProcessor({
                        Categories = eventStates.QuestCategories
                    })

                    return createButton(scope, "Quests", {
                        Size = props.ButtonSize,
                        Text = "Event Quests",
                        TextSize = props.ButtonTextSize,
                        Theme = props.ButtonTheme,
                        Gradient = Colors.Gradients.Blue,
                        Disabled = eventStates.IsInactive,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = function()
                            Actions.PromptEventQuests()
                        end,

                        [Children] = {
                            Claimable = scope:Computed(function(use, scope: typeof(scope))
                                if use(categoryStates.HasClaimableQuests) and not use(eventStates.IsInactive) then
                                    return props.NotificationIconComponent(scope, {})
                                end
                            end)
                        }
                    })
                end
            end),
            ClaimAllQuests = scope:Computed(function(use, scope: typeof(scope))
                if
                    use(isClaimAllAllowed)
                    and not use(eventStates.IsInactive)
                    and not use(props.HiddenActions.ClaimAllQuests)
                then
                    local _questCategory = scope:KeyOf(eventStates.QuestCategories, 1)
                    local categoryStates = scope:QuestCategoryProcessor({
                        Categories = eventStates.QuestCategories
                    })

                    return createButton(scope, "ClaimAllQuests", {
                        Size = props.ButtonSize,
                        Text = "Claim All",
                        TextSize = props.ButtonTextSize,
                        Theme = props.ButtonTheme,
                        Gradient = Colors.Gradients.Green,
                        Disabled = scope:Not(eventStates.HasStarted),
                        Visible = categoryStates.HasClaimableQuests,
                        LayoutOrder = 5,

                        [OnEvent("Activated")] = function()
                            Actions.ClaimQuestCategories(peek(categoryStates.Categories))
                        end,

                        [Children] = {
                            Claimable = scope:Computed(function(use, scope: typeof(scope))
                                if use(categoryStates.HasClaimableQuests) and not use(eventStates.IsInactive) then
                                    return props.NotificationIconComponent(scope, {})
                                end
                            end)
                        }
                    })
                end
            end),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasActions) and not use(props.HiddenActions.Actions) then
                    return scope:ForPairs(
                        eventStates.Actions,
                        function(use, scope: typeof(scope), index: number, actionInfo)
                            local args = actionInfo.Arguments or {}
                            local layoutOrder = actionInfo.LayoutOrder or 0

                            return index,
                                createButton(scope, `Action{index}`, {
                                    Size = props.ButtonSize,
                                    Text = actionInfo.Text,
                                    TextSize = props.ButtonTextSize,
                                    Theme = props.ButtonTheme,
                                    Color = actionInfo.Color,
                                    Gradient = actionInfo.Gradient or eventStates.ActiveGradient,
                                    Disabled = scope:Or(eventStates.IsInactive, Shared.IsInGame),
                                    LayoutOrder = 100 + layoutOrder,

                                    [OnEvent("Activated")] = function()
                                        Actions[actionInfo.Action](table.unpack(args))
                                    end
                                })
                        end
                    )
                end
            end)
        }
    }))
end
