local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local doCleanup = Fusion.doCleanup
local innerScope = Fusion.innerScope

local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo)
}

type Properties = {
    [any]: any
}
local Parameters = {
    TweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
    Height = 44,
    Padding = 6,
    Limit = 6,
    Lifetime = 3,
    Cooldown = 0.2
}

local function Notification(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local displayAmount = scope:Tween(props.Amount, Parameters.TweenInfo)
    local assetInfo = scope:AssetInfoProcessor(props.Asset)
    local displayName = scope:Fallback(assetInfo.Name, "Unknown Item")

    -- Styling
    local isVisible = scope:Fallback(props.Visible, true)
    local intro = scope:Intro(15, nil, nil, isVisible)
    local transparency = scope:Lerp(1, 0, intro)
    local greenSpring = scope:Spring(scope:Value(0), 10)
    local amountTextScale = scope:Spring(scope:Value(0), 15)

    scope:Observer(props.Amount):onBind(function()
        amountTextScale:addVelocity(20)
        greenSpring:addVelocity(50)
    end)

    return scope:New "Frame" {
        Size = UDim2.fromOffset(360, Parameters.Height),
        Position = props.Position,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = scope:Lerp(UDim2.fromScale(1.5, 0.5), UDim2.fromScale(1, 0.5), intro),
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = scope:Lerp(1, 0.25, intro),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Color = assetInfo.Gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.4, 0),
                            NumberSequenceKeypoint.new(0.9, 1),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = scope:Lerp(UDim.new(), UDim.new(0, -32), amountTextScale),

                        [Children] = {
                            scope:AssetIcon({
                                Asset = props.Asset,
                                Size = UDim2.fromOffset(64, 64),
                                Position = UDim2.fromScale(0.5, 0.5),
                                Rotation = scope:Lerp(0, 30, amountTextScale),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = scope:Lerp(1, 0, intro),
                                Shining = true,
                                HasTooltip = true,
                                LayoutOrder = 1,

                                [Children] = {
                                    scope:New "UIScale" {
                                        Scale = scope:Lerp(1, 2, amountTextScale)
                                    }
                                }
                            }),
                            scope:Block({
                                Size = UDim2.fromOffset(0, 22),
                                AutomaticSize = Enum.AutomaticSize.None,
                                LayoutOrder = 2,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:GlowTextLabel({
                                        Size = UDim2.fromScale(0, 1),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local displayName = use(displayName)
                                            local displayAmount = use(displayAmount)
                                            return `+{Utils.formatNumber(displayAmount)}x {displayName}`
                                        end),
                                        TextTransparency = transparency,
                                        StrokeTransparency = transparency,
                                        TextSize = 22,
                                        TextGradient = scope:ScrollingGradient({
                                            ColorSequence = assetInfo.Gradient
                                        }),
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    })
                                }
                            })
                        }
                    }),
                    scope:Stroke({
                        Inset = 3,
                        Thickness = 3,
                        Color = Colors.Black,
                        CornerRadius = UDim.new(1, 0),
                        Transparency = scope:Lerp(1, 0.25, intro),
                        ZIndex = -100,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.4, 0),
                                NumberSequenceKeypoint.new(0.9, 1),
                                NumberSequenceKeypoint.new(1, 1)
                            })
                        }
                    })
                }
            }
        }
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local amountStates = {}
    local activeNotifications = {}
    local orderedNotifications = {}
    local activeState = scope:Value(activeNotifications)
    local orderedState = scope:Value(orderedNotifications)

    local cooldownTime = 0
    local queuedItems = {}

    local function createNewNotification(asset: string)
        local scope = innerScope(scope)
        local cleanupThread

        local isVisible = scope:Value(false)
        local amount = scope:Value(queuedItems[asset])
        local increaseGoal = scope:Value(1)
        local increaseSpring = scope:Spring(increaseGoal, 15)
        increaseGoal:set(0)

        amountStates[asset] = amount
        queuedItems[asset] = nil

        local notificationIndex = scope:Value(1)
        local notification = Notification(scope, {
            Asset = asset,
            Position = scope:Spring(
                scope:Computed(function(use, scope: typeof(scope))
                    local notificationIndex = use(notificationIndex)
                    return UDim2.new(
                        1,
                        0,
                        0.5,
                        (notificationIndex - 1) * (Parameters.Height + Parameters.Padding) + Parameters.Height / 2
                    )
                end),
                15
            ),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = scope:Lerp(Colors.Black, Colors.Black:Lerp(Colors.White, 1), increaseSpring),
            Amount = amount,
            Visible = isVisible,
            ZIndex = scope:Lerp(1, 100, increaseSpring),

            [Children] = scope:New "UIScale" {
                Scale = scope:Lerp(1, 1.5, increaseSpring)
            }
        })
        table.insert(activeNotifications, notification)
        table.insert(orderedNotifications, 1, notification)
        activeState:set(activeNotifications)
        orderedState:set(orderedNotifications)
        isVisible:set(true)

        local function removeNotification()
            isVisible:set(false)

            if amountStates[asset] == amount then
                amountStates[asset] = nil
            end
            local orderedIndex = table.find(orderedNotifications, notification)
            if orderedIndex then
                table.remove(orderedNotifications, orderedIndex)
                orderedState:set(orderedNotifications)
                cleanupThread = task.delay(0.4, doCleanup, scope)
            end
        end

        local function updateNotificationIndex()
            local newIndex = table.find(orderedNotifications, notification)
            if not newIndex then
                return
            end
            if not peek(isVisible) then
                return
            end

            if newIndex > Parameters.Limit then
                task.defer(removeNotification)
            else
                notificationIndex:set(newIndex)
            end
        end
        scope:Observer(orderedState):onChange(updateNotificationIndex)

        local function delayCleanup()
            if cleanupThread then
                pcall(task.cancel, cleanupThread)
            end
            cleanupThread = task.delay(Parameters.Lifetime, function()
                removeNotification()
            end)
        end

        -- If more of this item is added while notification is active, extend lifetime
        scope:Observer(amount):onBind(function()
            if peek(isVisible) then
                increaseSpring:addVelocity(5)
                delayCleanup()
            end
        end)

        -- Notification cleanup
        table.insert(scope, function()
            removeNotification()
            table.remove(activeNotifications, table.find(activeNotifications, notification))
            activeState:set(activeNotifications)

            if cleanupThread then
                pcall(task.cancel, cleanupThread)
                cleanupThread = nil
            end
        end)
    end

    scope:BindAction("SendItemNotification", function(item: string, amount: number)
        if amountStates[item] then
            amountStates[item]:set(peek(amountStates[item]) + amount)
        elseif queuedItems[item] then
            queuedItems[item] += amount
        else
            local now = os.clock()
            local cooldownTimeLeft = math.max(cooldownTime - now, 0)

            queuedItems[item] = amount
            cooldownTime = now + cooldownTimeLeft + Parameters.Cooldown
            task.delay(cooldownTimeLeft, createNewNotification, item)
        end
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.new(0, 360, 0, 320),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },

            activeState
        }
    }
end
