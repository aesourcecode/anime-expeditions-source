local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local OfferState = require(script.Parent.OfferState)
local Shared = require(Package.Shared)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
}

export type Properties = {
    StartsAt: Fusion.UsedAs<number?>?,
    EndsAt: Fusion.UsedAs<number?>?,
    Now: Fusion.UsedAs<number>?,
    LayoutOrder: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local now = props.Now or Shared.ServerTime
    local text = scope:Computed(function(use)
        return OfferState.TimerText(use(props.StartsAt), use(props.EndsAt), use(now))
    end)
    local gradient = scope:Computed(function(use)
        local availability = OfferState.Availability(use(props.StartsAt), use(props.EndsAt), use(now))
        if availability == "Upcoming" then
            return Colors.Gradients.BrightBlue
        end
        if availability == "Ended" then
            return Colors.Gradients.Grey
        end
        return Colors.Gradients.BrightRed
    end)

    return scope:StyledIconLabel({
        Name = "Countdown",
        Size = UDim2.fromOffset(0, 36),
        AutomaticSize = Enum.AutomaticSize.X,
        Visible = scope:IsValid(text),
        Text = text,
        TextSize = 20,
        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
        Icon = Images.Icons_26px.Clock,
        IconSize = UDim2.fromOffset(26, 26),
        Padding = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 12),
        Theme = "Outlined",
        Gradient = gradient,
        BackgroundTransparency = 0,
        CornerRadius = UDim.new(1, 0),
        LayoutOrder = props.LayoutOrder
    })
end
