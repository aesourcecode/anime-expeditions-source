-- Soul Furnace forge card (5.0 preview). New: no existing card has soul cost + craft
-- timer + tier lock. Built from InnerGlow, Icon_26px, StyledTextLabel, Bar and
-- PrimaryButton; sizes follow Shop.ShopItem (230x300, 56 high action).
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    InnerGlowBlock = require(Package.Components.Base.StyledBlock.InnerGlow),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Bar = require(Package.Components.Base.Bar),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type ForgeInfo = {
    Name: string,
    Icon: string,
    Cost: number,
    CraftTime: number,
    Bars: number,
    Gradient: ColorSequence
}
type Properties = {
    Info: Fusion.UsedAs<ForgeInfo>,
    Bars: Fusion.UsedAs<number>,
    Souls: Fusion.UsedAs<number>,
    -- Seconds left on this item's forge; 0 = ready to use, nil = not forging
    EndsIn: Fusion.UsedAs<number?>,
    OnForge: (() -> ())?,
    [any]: any
}

const TIER_NAMES = { [0] = "I", [4] = "II", [8] = "III" }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local info = props.Info
    local gradient = scope:KeyOf(info, "Gradient")
    local brightGradient = scope:Output(Utils.overlayGradient, gradient)
    local isLocked = scope:Computed(function(use)
        return use(props.Bars) < use(info).Bars
    end)
    local status = scope:Computed(function(use)
        local endsIn = use(props.EndsIn)
        if use(isLocked) then
            return "Locked"
        elseif endsIn == 0 then
            return "Ready"
        elseif endsIn then
            return "Forging"
        end
        return "Available"
    end)

    return scope:InnerGlowBlock({
        Size = UDim2.fromOffset(230, 300),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Gradient = gradient,
        Padding = UDim.new(0, 6),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 10),
                PaddingLeft = UDim.new(0, 10),
                PaddingRight = UDim.new(0, 10)
            },
            Icon = scope:New "Frame" {
                Size = UDim2.fromOffset(96, 96),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.25,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0.1, 0)
                    },
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(64, 64),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = scope:KeyOf(info, "Icon"),
                        ImageGradient = brightGradient,
                        ImageTransparency = scope:Switch(isLocked)({
                            [false] = 0,
                            [true] = 0.6
                        })
                    })
                }
            },
            Name = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:KeyOf(info, "Name"),
                TextSize = 24,
                TextGradient = brightGradient,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Center,
                LayoutOrder = 10
            }),
            Detail = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use)
                    local info = use(info)
                    if use(isLocked) then
                        return `Needs {info.Bars} Heat Bars`
                    end
                    return `Forge time {info.CraftTime}s`
                end),
                TextSize = 18,
                TextTransparency = 0.25,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Center,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 20,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Action = scope:Computed(function(use, scope: typeof(scope))
                local status = use(status)
                if status == "Forging" then
                    local endsIn = use(props.EndsIn) :: number
                    local craftTime = use(info).CraftTime
                    return scope:Block({
                        Size = UDim2.new(1, 0, 0, 56),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 30,

                        [Children] = {
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = string.format("Forging %d:%02d", endsIn // 60, endsIn % 60),
                                TextSize = 22
                            }),
                            scope:Bar({
                                Size = UDim2.new(1, -8, 0, 12),
                                Progress = 1 - endsIn / craftTime,
                                Gradient = gradient,
                                Divisions = 0,
                                LayoutOrder = 10
                            })
                        }
                    })
                end
                return scope:PrimaryButton({
                    Size = UDim2.new(1, 0, 0, 56),
                    Text = scope:Computed(function(use)
                        local info = use(info)
                        if status == "Locked" then
                            return `Tier {TIER_NAMES[info.Bars] or ""}`
                        elseif status == "Ready" then
                            return "Use"
                        end
                        return Utils.formatNumber(info.Cost)
                    end),
                    TextSize = 22,
                    Icon = if status == "Locked"
                        then Images.Icons_26px.Locked
                        elseif status == "Ready" then Images.Icons_26px.Check
                        else Images.Icons_26px.Flame,
                    Alignment = "Center",
                    Gradient = Colors.Gradients.Green,
                    Disabled = scope:Computed(function(use)
                        return status == "Locked" or (status == "Available" and use(props.Souls) < use(info).Cost)
                    end),
                    LayoutOrder = 30,

                    [OnEvent("Activated")] = function()
                        if props.OnForge and status ~= "Locked" then
                            props.OnForge()
                        end
                    end
                })
            end)
        }
    })
end
