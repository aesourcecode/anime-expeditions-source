local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local Out = Fusion.Out
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local UI = require(script.UI)
local Components = {
    EventData = require(script.Data),
    TitleLogo = require(script.TitleLogo),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions)
}
local Pages = {
    Home = require(script.Pages.Home),
    Shop = require(script.Pages.Shop),
    Missions = require(script.Pages.Missions),
    Capsules = require(script.Pages.Capsules),
    Evolution = require(script.Pages.Evolution),
    Battle = require(script.Pages.Battle)
}
local Navigation = {
    { Key = "Home", Text = "Event", Icon = Images.Icons_26px.Compass },
    { Key = "Shop", Text = "Shop", Icon = Images.Icons_26px.Coins },
    { Key = "Missions", Text = "Missions", Icon = Images.Icons_26px.Quests },
    { Key = "Capsules", Text = "Capsules", Icon = Images.Icons_26px.Gift },
    { Key = "Evolution", Text = "Evolution", Icon = Images.Icons_26px.Evolve },
    { Key = "Battle", Text = "Play Event", Icon = Images.Icons_26px.DualSwords }
}

return function(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, State, UI, Components)

    -- Event States
    local eventStates = props.EventStates
    local selected = props.SelectedPage or scope:Value(props.InitialPage or "Home")
    local gradient = eventStates.Gradient
    local data = scope:EventData(props)

    -- Layout States
    local deviceScale = scope:DeviceScale()
    local availableSize = scope:Value(Vector2.new(1280, 952))
    local compositionSize = scope:Value(Vector2.new(1280, 952))
    local effectiveScale = scope:Computed(function(use)
        return math.max(use(compositionSize).X / 1280, 0.01)
    end)

    -- Feedback States
    local notice = scope:Value("")
    local noticeThread

    -- Callbacks
    local function navigate(page)
        selected:set(page)
        notice:set("")
    end
    local function request(actionName, callback)
        if props.Preview then
            notice:set(`Preview · {actionName}`)
            if noticeThread then
                task.cancel(noticeThread)
            end
            noticeThread = task.delay(2.5, function()
                notice:set("")
                noticeThread = nil
            end)
            return false
        elseif callback then
            return callback()
        end
        return false
    end
    table.insert(scope, function()
        if noticeThread then
            task.cancel(noticeThread)
        end
    end)

    -- Navigation
    local buttonProps = {}
    local pageButtons = {}
    local actionKeys = {
        Shop = "Shop",
        Missions = "Quests",
        Battle = "Stages"
    }

    for index, entry in Navigation do
        local isPlayAction = entry.Key == "Battle"
        local props = {
            Name = `KaijuTab_{entry.Key}`,
            Text = entry.Text,
            Icon = entry.Icon,
            TextSize = 22,
            Size = UDim2.fromOffset(if isPlayAction then 96 else 0, UI.Layout.ButtonHeight),
            LayoutOrder = index,
            Disabled = false,
            Gradient = scope:Computed(function(use)
                if isPlayAction then
                    return Colors.Gradients.Green
                end
                return if use(selected) == entry.Key then use(gradient) else Colors.Gradients.DarkGrey
            end),
            Outlined = scope:IsEqual(selected, entry.Key),

            [OnEvent("Activated")] = function()
                navigate(entry.Key)
            end
        }
        local actionKey = actionKeys[entry.Key]

        if actionKey then
            buttonProps[actionKey] = props
        else
            pageButtons[index] = scope:PrimaryButton(props)
        end
    end

    return scope:New "Frame" {
        Name = "KaijuEventScene",
        LayoutOrder = 10,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        [Children] = {
            scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
            -- EventNavigation owns the left screen inset.
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", nil, true),
                PaddingRight = scope:InsetPadding("Right", nil, true),
                PaddingBottom = scope:InsetPadding("Bottom", nil, true)
            },
            scope:New "Frame" {
                Name = "SafeContent",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                [Out("AbsoluteSize")] = availableSize,

                [Children] = {
                    scope:New "Frame" {
                        Name = "Composition",
                        Size = UDim2.fromOffset(1280, 952),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        [Out("AbsoluteSize")] = compositionSize,
                        [Children] = {
                            scope:New "UIScale" {
                                Scale = scope:Computed(function(use)
                                    local size = use(availableSize)
                                    local currentScale = use(deviceScale)
                                    return math.min(1, size.X / (1280 * currentScale), size.Y / (952 * currentScale))
                                end)
                            },
                            Title = scope:TitleLogo({ EventStates = eventStates }),
                            Page = scope:New "Frame" {
                                Name = "CurrentPage",
                                Size = UDim2.fromOffset(1280, 700),
                                Position = UDim2.fromOffset(0, 128),
                                BackgroundTransparency = 1,
                                [Children] = scope:Computed(function(use, pageScope)
                                    local key = use(selected)
                                    return Pages[key](pageScope, {
                                        EventStates = eventStates,
                                        Data = data,
                                        Gradient = gradient,
                                        UIScale = effectiveScale,
                                        Preview = props.Preview,
                                        Navigate = navigate,
                                        Request = request
                                    })
                                end)
                            },
                            Navigation = scope:EventActions({
                                Name = "EventNavigationFooter",
                                Size = UDim2.fromOffset(UI.Layout.Width, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromOffset(UI.Layout.Margin, 844),
                                EventStates = eventStates,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                ButtonSize = UDim2.fromOffset(0, UI.Layout.ButtonHeight),
                                ButtonTextSize = 22,
                                ButtonProps = buttonProps,
                                Padding = UDim.new(0, UI.Layout.Gap),
                                PaddingLeft = UDim.new(),
                                PaddingRight = UDim.new(),

                                OnAction = function(key, callback)
                                    if key == "Shop" or key == "Quests" or key == "Stages" then
                                        callback()
                                    else
                                        request(key, callback)
                                    end
                                end,

                                Content = pageButtons
                            }),
                            Notice = scope:Copy({
                                Text = notice,
                                Size = UDim2.fromOffset(1280, 26),
                                Position = UDim2.fromOffset(0, 906),
                                TextSize = 20,
                                Body = true,
                                TextXAlignment = Enum.TextXAlignment.Center
                            })
                        }
                    }
                }
            }
        }
    }
end
