local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Level: Fusion.UsedAs<number>,
    Exp: Fusion.UsedAs<number>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local maxLevel = scope:KeyOf(Dependencies.Information.UnitLevelInfo, "MaxLevel")
    local isMaxed = scope:Computed(function(use, scope: typeof(scope))
        local level = use(props.Level) or 0
        local maxLevel = use(maxLevel) or 30
        return level >= maxLevel
    end)

    local nextLevelTotalExp = scope:Computed(function(use, scope: typeof(scope))
        local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
        if UnitLevelInfo.GetTotalLevelEXP then
            local level = use(props.Level) or 0
            return UnitLevelInfo:GetTotalLevelEXP(level + 1)
        end
    end)

    local nextLevelExp = scope:Computed(function(use, scope: typeof(scope))
        local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
        if UnitLevelInfo.GetLevelEXP then
            local level = use(props.Level) or 0
            local maxLevel = use(maxLevel) or 0
            return UnitLevelInfo:GetLevelEXP(math.min(level + 1, maxLevel))
        end
    end)

    local levelExp = scope:Computed(function(use, scope: typeof(scope))
        local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
        if UnitLevelInfo.GetTotalLevelEXP then
            local level = use(props.Level) or 0
            local exp = use(props.Exp) or 0
            return exp - UnitLevelInfo:GetTotalLevelEXP(level)
        end
    end)

    local barProgress = scope:Computed(function(use, scope: typeof(scope))
        local nextLevelExp = use(nextLevelExp)
        local levelExp = use(levelExp)
        local isMaxed = use(isMaxed)
        if isMaxed or not nextLevelExp or not levelExp then
            return 1
        end
        return math.clamp(levelExp / nextLevelExp, 0, 1)
    end)

    return scope:Block({
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
        LayoutOrder = props.LayoutOrder or 2,

        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 4),
                LayoutOrder = 1,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 20),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local level = use(props.Level) or 0
                            local maxLevel = use(maxLevel) or 1
                            return `Lvl {level} {Utils.transparency(`/ {maxLevel}`, 0.25)}`
                        end),
                        TextSize = 20,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextYAlignment = Enum.TextYAlignment.Bottom
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 20),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local levelExp = use(levelExp) or 0
                            if use(isMaxed) then
                                return `{Utils.formatNumber(math.round(levelExp))} EXP`
                            end

                            local nextLevelExp = use(nextLevelExp)
                            local suffix = ""

                            if type(nextLevelExp) == "number" then
                                suffix = `/{Utils.formatNumber(math.round(nextLevelExp))}`
                            end
                            return `{Utils.formatNumber(math.round(levelExp))}{suffix} EXP`
                        end),
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextYAlignment = Enum.TextYAlignment.Bottom,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })
                }
            }),
            scope:New "Frame" {
                Size = UDim2.new(1, 0, 0, 12),
                BackgroundTransparency = 1,
                LayoutOrder = 2,

                [Children] = {
                    scope:Bar({
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Progress = barProgress,
                        Gradient = Colors.Gradients.BrightYellow,
                        IdleShine = true,
                        UseSpring = false
                    })
                }
            }
        }
    })
end
