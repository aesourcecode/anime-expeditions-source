local Package = script:FindFirstAncestor("FusionPackage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CarouselController = require(script.Parent.CarouselController)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local OfferState = require(script.Parent.OfferState)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(script.Parent.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    Button = require(Package.Components.Base.Button),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    BundleCard = require(script.Parent.BundleCard)
}

export type Properties = Types.Actions & {
    Offers: Fusion.UsedAs<{ Types.Offer }>,
    Interval: number?,
    Paused: Fusion.UsedAs<boolean>?,
    Visible: Fusion.UsedAs<boolean>?,
    UIScale: Fusion.UsedAs<number>?,
    LayoutOrder: number?,
    OnSelectionChanged: ((key: string?) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local now = props.Now or Shared.ServerTime
    local controller = CarouselController.new(props.Interval)

    -- Selection and interaction
    local selected = scope:Value(nil)
    local hovering = false
    local windowFocused = true
    local touch = nil
    local component
    local activeOffers = scope:Computed(function(use)
        local offers = use(props.Offers) or {}
        local output = {}
        for _, offer in offers do
            if OfferState.Availability(use(offer.StartsAt), use(offer.EndsAt), use(now)) == "Active" then
                table.insert(output, offer)
            end
        end
        return output
    end)
    local offerKeys = scope:Computed(function(use)
        local keys = {}
        for _, offer in use(activeOffers) do
            table.insert(keys, offer.Key)
        end
        return keys
    end)
    local current = scope:Computed(function(use)
        local selectedKey = use(selected)
        -- The clock-filtered list returns mutable tables on every tick. Keep it out of
        -- the rendered slide's dependencies so its ModelDisplay keeps its lifetime.
        for _, offer in use(props.Offers) or {} do
            if offer.Key == selectedKey then
                return offer
            end
        end
    end)

    -- Callbacks
    local function setSelected(key)
        if key ~= peek(selected) then
            selected:set(key)
            if props.OnSelectionChanged then
                props.OnSelectionChanged(key)
            end
        end
    end
    local function move(direction)
        setSelected(controller:Move(peek(offerKeys), direction, os.clock()))
    end
    local function update()
        local focusedObject = GuiService.SelectedObject
        local hasSelection = focusedObject and component and focusedObject:IsDescendantOf(component)
        local paused = hovering
            or touch ~= nil
            or hasSelection
            or not windowFocused
            or peek(props.Paused) == true
            or peek(props.Busy) == true
            or peek(props.Visible) == false
        setSelected(controller:Update(peek(offerKeys), os.clock(), paused == true))
    end
    table.insert(scope, scope:Observer(offerKeys):onBind(update))
    table.insert(scope, RunService.Heartbeat:Connect(update))
    table.insert(
        scope,
        UserInputService.WindowFocusReleased:Connect(function()
            windowFocused = false
            touch = nil
        end)
    )
    table.insert(
        scope,
        UserInputService.WindowFocused:Connect(function()
            windowFocused = true
        end)
    )
    table.insert(
        scope,
        UserInputService.InputEnded:Connect(function(input)
            if input == touch then
                touch = nil
            end
        end)
    )

    component = scope:New "Frame" {
        Name = "FeaturedCarousel",
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = scope:And(scope:IsGreaterThan(scope:Length(activeOffers), 0), scope:IsNotEqual(props.Visible, false)),
        LayoutOrder = props.LayoutOrder,

        [OnEvent("MouseEnter")] = function()
            hovering = true
        end,
        [OnEvent("MouseLeave")] = function()
            hovering = false
        end,
        [OnEvent("InputBegan")] = function(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                touch = input
            end
        end,

        [Children] = {
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 10),
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Slide = scope:Computed(function(use, scope: typeof(scope))
                local offer = use(current)
                if not offer then
                    return
                end
                return scope:BundleCard({
                    Offer = offer,
                    Featured = true,
                    Now = now,
                    Busy = props.Busy,
                    OnPurchase = props.OnPurchase,
                    OnGift = props.OnGift,
                    OnPreview = props.OnPreview,
                    UIScale = props.UIScale
                })
            end),
            Navigation = scope:Sizeless({
                Name = "CarouselNavigation",
                ZIndex = 200,

                [Children] = {
                    scope:DarkGrayButton({
                        Name = "PreviousOffer",
                        Visible = scope:IsGreaterThan(scope:Length(activeOffers), 1),
                        Size = UDim2.fromOffset(44, 52),
                        Position = UDim2.new(0, 10, 0.65, 0),
                        AnchorPoint = Vector2.new(0, 0.5),
                        CornerRadius = UDim.new(0, 6),
                        Icon = Images.Icons_26px.RightArrow,
                        IconMirrorXAxis = true,
                        IconSize = UDim2.fromOffset(26, 26),
                        Gradient = Colors.Gradients.BrightPurple,
                        InactiveGradient = ColorSequence.new(Colors.Gray),

                        [Keys.Tooltip] = "Previous Bundle",
                        [OnEvent("Activated")] = function()
                            move(-1)
                        end
                    }),
                    scope:Block({
                        Name = "SlideIndicators",
                        Size = UDim2.fromOffset(0, 36),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Position = UDim2.new(0.5, 0, 1, -6),
                        AnchorPoint = Vector2.new(0.5, 1),
                        Visible = scope:IsGreaterThan(scope:Length(activeOffers), 1),
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(),
                        LayoutOrder = 10,

                        [Children] = scope:ForPairs(offerKeys, function(use, scope: typeof(scope), index, key)
                            local isSelected = scope:IsEqual(selected, key)
                            local button = scope:Value()
                            local states = scope:ButtonStates(button, nil, nil, nil, { HoverSelectionSpring = true })
                            local indicatorWidth = scope:Tween(
                                scope:Switch(isSelected)({
                                    [true] = 28,
                                    [false] = 8
                                }),
                                TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                            )
                            return key,
                                button:set(scope:Button({
                                    Name = "Slide_" .. key,
                                    Size = scope:Computed(function(use)
                                        return UDim2.fromOffset(use(indicatorWidth) + 20, 36)
                                    end),
                                    DisableScaling = true,
                                    LayoutOrder = index,

                                    [Keys.Tooltip] = `Featured Bundle {index}`,
                                    [OnEvent("Activated")] = function()
                                        setSelected(controller:Select(peek(offerKeys), key, os.clock()))
                                    end,

                                    Content = scope:RoundFrame({
                                        Size = scope:Computed(function(use)
                                            return UDim2.fromOffset(use(indicatorWidth), 8)
                                        end),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        CornerRadius = UDim.new(1, 0),
                                        BackgroundColor3 = Colors.White,
                                        BackgroundTransparency = scope:Computed(function(use)
                                            return if use(isSelected)
                                                then 0
                                                else 0.55 - use(states.HoverSelectionSpring) * 0.45
                                        end),

                                        -- DirectChildren stays outside RoundFrame's
                                        -- clipped fill layer.
                                        DirectChildren = scope:Stroke({
                                            Thickness = 2,
                                            Color = Colors.Black,
                                            Transparency = 0.25,
                                            CornerRadius = UDim.new(1, 0)
                                        }),
                                        [Children] = scope:New "UIGradient" {
                                            Color = scope:Switch(isSelected)({
                                                [true] = Colors.Gradients.BrightPurple,
                                                [false] = Colors.Gradients.SolidWhite
                                            }),
                                            Rotation = 90
                                        }
                                    })
                                }))
                        end)
                    }),
                    scope:DarkGrayButton({
                        Name = "NextOffer",
                        Visible = scope:IsGreaterThan(scope:Length(activeOffers), 1),
                        Size = UDim2.fromOffset(44, 52),
                        Position = UDim2.new(1, -10, 0.65, 0),
                        AnchorPoint = Vector2.new(1, 0.5),
                        CornerRadius = UDim.new(0, 6),
                        Icon = Images.Icons_26px.RightArrow,
                        IconSize = UDim2.fromOffset(26, 26),
                        Gradient = Colors.Gradients.BrightPurple,
                        InactiveGradient = ColorSequence.new(Colors.Gray),
                        LayoutOrder = 20,

                        [Keys.Tooltip] = "Next Bundle",
                        [OnEvent("Activated")] = function()
                            move(1)
                        end
                    })
                }
            })
        }
    }
    return component
end
