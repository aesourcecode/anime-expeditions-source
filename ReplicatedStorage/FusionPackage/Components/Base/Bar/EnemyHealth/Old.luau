local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

type Properties = {
    Progress: Fusion.UsedAs<number>,
    Divisions: Fusion.UsedAs<number>,
    Color: Fusion.UsedAs<Color3 | ColorSequence>,
    BackgroundColor: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,

    SubProgress: Fusion.UsedAs<number>?,
    SubColor: Fusion.UsedAs<Color3 | ColorSequence>,

    VisualizeDecrease: Fusion.UsedAs<boolean>?,
    Detailed: Fusion.UsedAs<boolean>?,

    [any]: any
}

local function decreaseVisual(scope: Fusion.Scope, progress: Fusion.UsedAs<number>?, zIndex: number)
    local scope = innerScope(scope, Fusion, Components)

    local decreaseProgress = scope:Value(peek(progress) or 0)
    local oldProgress = peek(progress) or 0
    local transparency = scope:Spring(scope:Value(1), 4)

    local isVisible = scope:Value(false)
    local delayThread

    table.insert(
        scope,
        scope:Observer(progress):onChange(function()
            local newProgress = peek(progress) or 0
            local change = newProgress - oldProgress

            if change < 0 then
                isVisible:set(true)

                if delayThread then
                    pcall(task.cancel, delayThread)
                    delayThread = nil
                end

                decreaseProgress:set(peek(progress))
                transparency:setPosition(0.25)

                delayThread = task.delay(1, function()
                    isVisible:set(false)
                end)
            else
                decreaseProgress:set(newProgress)
                isVisible:set(false)
            end
            oldProgress = newProgress
        end)
    )

    table.insert(scope, function()
        if delayThread then
            pcall(task.cancel, delayThread)
            delayThread = nil
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(isVisible) then
            return scope:New "Frame" {
                Size = UDim2.new(1, -6, 1, -6),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = transparency,
                ZIndex = zIndex,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.999, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Offset = scope:Spring(
                            scope:Computed(function(use, scope: typeof(scope))
                                local progress = use(decreaseProgress) or 0
                                return Vector2.new(math.clamp(progress - 1, -1, 0), 0)
                            end),
                            12
                        )
                    }
                }
            }
        end
    end)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)

    local hasSubProgress = scope:Computed(function(use, scope: typeof(scope))
        local subProgress = use(props.SubProgress)
        return type(subProgress) == "number" and subProgress > 0
    end)
    local hasDivisions = scope:Computed(function(use, scope: typeof(scope))
        local divisions = use(props.Divisions) or 6
        return divisions > 0
    end)

    local fillTransparency = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            return if use(hasSubProgress) then 0.35 else 0
        end),
        8
    )
    local fillColor = scope:Computed(function(use, scope: typeof(scope))
        local color = use(props.Color)
        if typeof(color) == "Color3" then
            return color
        end
        return Colors.White
    end)
    local fillGradient = scope:Computed(function(use, scope: typeof(scope))
        local color = use(props.Color)
        if typeof(color) == "ColorSequence" then
            return color
        end
        return Colors.Gradients.SolidWhite
    end)
    local subColor = scope:Computed(function(use, scope: typeof(scope))
        local color = use(props.SubColor)
        if typeof(color) == "Color3" then
            return color
        end
        return Colors.White
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.new(1, 0, 1, 0),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        BackgroundTransparency = props.BackgroundTransparency or 0,
        BackgroundColor3 = props.BackgroundColor or Colors.Black,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = UDim.new(1, 0)
            },

            Fill = scope:New "Frame" {
                Size = UDim2.new(1, -6, 1, -6),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = fillColor,
                BackgroundTransparency = fillTransparency,
                ZIndex = -100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Color = fillGradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.999, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local progress = use(props.Progress) or 0
                            return Vector2.new(math.clamp(progress - 1, -1, 0), 0)
                        end)
                    }
                }
            },
            SubFill = scope:Computed(function(use, scope: typeof(scope))
                if use(hasSubProgress) then
                    local subTransparency = scope:Spring(scope:Value(0), 8)

                    local subGradient = scope:Computed(function(use, scope: typeof(scope))
                        local color = use(props.SubColor)
                        if typeof(color) == "ColorSequence" then
                            return color
                        end
                        return Colors.Gradients.SolidWhite
                    end)

                    table.insert(
                        scope,
                        scope:Observer(props.Progress):onChange(function()
                            subTransparency:addVelocity(10)
                            fillTransparency:addVelocity(-10)
                        end)
                    )

                    return scope:New "Frame" {
                        Size = UDim2.new(1, -6, 1, -6),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = subColor,
                        BackgroundTransparency = subTransparency,
                        ZIndex = -80,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            },
                            scope:New "UIGradient" {
                                Color = subGradient,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.999, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                Offset = scope:Computed(function(use, scope: typeof(scope))
                                    local progress = use(props.SubProgress) or 0
                                    return Vector2.new(math.clamp(progress - 1, -1, 0), 0)
                                end)
                            }
                        }
                    }
                end
            end),
            Detailed = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Detailed) ~= false then
                    return {
                        Divisions = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasDivisions) then
                                local divisionTable = scope:Computed(function(use, scope: typeof(scope))
                                    local divisions = use(props.Divisions) or 6
                                    return table.create(divisions, true)
                                end)

                                return scope:New "Folder" {
                                    [Children] = {
                                        scope:New "UIListLayout" {
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            HorizontalFlex = Enum.UIFlexAlignment.SpaceEvenly,
                                            VerticalFlex = Enum.UIFlexAlignment.SpaceEvenly
                                        },
                                        scope:ForPairs(
                                            divisionTable,
                                            function(use, scope: typeof(scope), index: number)
                                                return index,
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(0, 3, 1, 0),
                                                        BackgroundColor3 = Color3.new(),
                                                        BackgroundTransparency = 0.75,
                                                        ZIndex = -50
                                                    }
                                            end
                                        )
                                    }
                                }
                            end
                        end),
                        DecreaseVisual = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.VisualizeDecrease) then
                                return decreaseVisual(scope, props.Progress, -150)
                            end
                        end),
                        SubDecreaseVisual = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.VisualizeDecrease) and use(hasSubProgress) then
                                return decreaseVisual(scope, props.SubProgress, -90)
                            end
                        end),
                        Shadow = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.65,
                            BackgroundColor3 = Color3.new(),
                            ZIndex = -50,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(1, 0)
                                },
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.25, 1),
                                        NumberSequenceKeypoint.new(1, 0)
                                    }),
                                    Rotation = 90
                                }
                            }
                        }
                    }
                end
            end)
        }
    }
end
