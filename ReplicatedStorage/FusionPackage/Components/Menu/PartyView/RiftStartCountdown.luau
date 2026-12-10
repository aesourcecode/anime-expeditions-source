local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    EndTime: Fusion.UsedAs<number?>,
    LayoutOrder: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local now = scope:ServerTime()
    local remaining = scope:Computed(function(use)
        return math.max(0, math.ceil((use(props.EndTime) or 0) - use(now)))
    end)
    local timerText = scope:Computed(function(use)
        local seconds = use(remaining)
        if seconds == 0 then
            return "Starting..."
        end
        return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
    end)
    local timerColor = scope:Computed(function(use)
        return if use(remaining) <= 10 then Colors.Red else Colors.LightYellow
    end)

    return scope:DarkGrayBlock({
        Name = "RiftStartCountdown",
        Size = UDim2.new(1, 0, 0, 48),
        AutomaticSize = Enum.AutomaticSize.None,
        CornerRadius = UDim.new(0, 6),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, -152, 1, 0),
                        Text = "Auto-Start",
                        TextSize = 22,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.new(0, 144, 1, 0),
                        Position = UDim2.fromScale(1, 0),
                        AnchorPoint = Vector2.new(1, 0),
                        Text = timerText,
                        TextColor3 = timerColor,
                        TextSize = 22,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Right
                    })
                }
            }
        }
    })
end
