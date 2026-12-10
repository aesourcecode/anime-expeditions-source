local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}

export type Properties = {
    Name: Fusion.UsedAs<string>?,
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    Rotation: Fusion.UsedAs<number>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    ZIndex: Fusion.UsedAs<number>?,

    Selected: Fusion.UsedAs<boolean>?,
    Active: Fusion.UsedAs<boolean>?,
    SpringDamping: Fusion.UsedAs<number>?,
    ScaleFactor: Fusion.UsedAs<number>?,
    DisableScaling: true?,

    HoverSound: Fusion.UsedAs<string>?,
    ClickSound: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties): Instance
    local scope = innerScope(scope, State)
    local context = RenderContext.get(scope)
    local inputGenerations = if context then setmetatable({}, { __mode = "k" }) else nil
    local pressGenerations
    local isCurrentPress
    local events = props
    if context then
        pressGenerations = {}
        events = table.clone(props)
        isCurrentPress = function(mouseButton)
            return peek(context.Active)
                and (pressGenerations[mouseButton] == nil or pressGenerations[mouseButton] == peek(context.Generation))
        end
        local function forward(eventName, mouseButton, beginsPress)
            local callback = props[OnEvent(eventName)]
            return function(...)
                if not peek(context.Active) then
                    return
                end
                if beginsPress then
                    pressGenerations[mouseButton] = peek(context.Generation)
                elseif not isCurrentPress(mouseButton) then
                    return
                end
                local callback = peek(callback)
                if callback then
                    callback(...)
                end
            end
        end
        events[OnEvent("MouseButton1Down")] = forward("MouseButton1Down", 1, true)
        events[OnEvent("MouseButton1Up")] = forward("MouseButton1Up", 1, false)
        events[OnEvent("MouseButton2Down")] = forward("MouseButton2Down", 2, true)
        events[OnEvent("MouseButton2Up")] = forward("MouseButton2Up", 2, false)
        events[OnEvent("MouseButton2Click")] = forward("MouseButton2Click", 2, false)
    end

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, nil, props.ScaleFactor, {
        UIScale = props.DisableScaling ~= true
    })

    return button:set(scope:New "TextButton" {
        Name = props.Name,
        Size = props.Size or UDim2.fromScale(1, 1),
        SizeConstraint = props.SizeConstraint,
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        BackgroundColor3 = props.BackgroundColor3,
        ClipsDescendants = props.ClipsDescendants,
        Interactable = if context
            then scope:Computed(function(use)
                return use(context.Active) and use(props.Interactable) ~= false
            end)
            else props.Interactable,
        Selected = props.Selected,
        Active = props.Active,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,
        Parent = props.Parent,

        ZIndex = scope:Computed(function(use, scope: typeof(scope))
            local zIndex = use(props.ZIndex) or 1
            local isHovering = use(buttonStates.Hovering)
            local isSelected = use(buttonStates.Selected)
            return if isHovering then zIndex + 100 elseif isSelected then zIndex + 50 else zIndex
        end),

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
        [Keys.Parallax] = props[Keys.Parallax],

        [Out("AbsoluteSize")] = props[Out("AbsoluteSize")],
        [Out("AbsolutePosition")] = props[Out("AbsolutePosition")],

        [OnEvent("Activated")] = function(...)
            if context and not peek(context.Active) then
                return
            end
            if context then
                local input = ...
                local started = input and inputGenerations[input]
                if started ~= nil and started ~= peek(context.Generation) then
                    return
                end
                if input then
                    if input.UserInputType == Enum.UserInputType.MouseButton1 and not isCurrentPress(1) then
                        return
                    end
                    if input.UserInputType == Enum.UserInputType.MouseButton2 and not isCurrentPress(2) then
                        return
                    end
                end
            end
            local clickSound = peek(props.ClickSound) or "Click2"
            scope:PlaySound(clickSound, 0.1)

            local callback = peek(props[OnEvent("Activated")])
            if callback then
                callback(...)
            end
        end,
        [OnEvent("MouseEnter")] = function(...)
            if context and not peek(context.Active) then
                return
            end
            local hoverSound = peek(props.HoverSound) or "Hover"
            scope:PlaySound(hoverSound, 0.1)

            local callback = peek(props[OnEvent("MouseEnter")])
            if callback then
                callback(...)
            end
        end,
        [OnEvent("MouseLeave")] = props[OnEvent("MouseLeave")],
        [OnEvent("MouseButton1Down")] = events[OnEvent("MouseButton1Down")],
        [OnEvent("MouseButton1Up")] = events[OnEvent("MouseButton1Up")],
        [OnEvent("MouseButton2Down")] = events[OnEvent("MouseButton2Down")],
        [OnEvent("MouseButton2Up")] = events[OnEvent("MouseButton2Up")],
        [OnEvent("MouseButton2Click")] = events[OnEvent("MouseButton2Click")],
        [OnEvent("InputBegan")] = if context
            then function(input, ...)
                if context and not peek(context.Active) then
                    return
                end
                inputGenerations[input] = peek(context.Generation)
                local callback = peek(props[OnEvent("InputBegan")])
                if callback then
                    callback(input, ...)
                end
            end
            else props[OnEvent("InputBegan")],

        [Children] = {
            props[Children],

            scope:Computed(function(use, scope: typeof(scope))
                if use(props.DisableScaling) == true then
                    return props.Content
                end

                return scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        UIScale = scope:New "UIScale" {
                            Scale = buttonStates.UIScale
                        },
                        props.Content
                    }
                }
            end)
        }
    })
end
