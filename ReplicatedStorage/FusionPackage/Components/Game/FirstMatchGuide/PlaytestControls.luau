local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

export type Properties = {
    Status: Fusion.UsedAs<string?>,
    GuideStatus: Fusion.UsedAs<string?>,
    Paused: Fusion.UsedAs<boolean?>,
    OnAction: (string) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local buttons = {}
    local actions = {
        { Name = "RestartDemo", Action = "start", Text = "Start / restart Luffy demo" },
        {
            Name = "PauseDemo",
            Action = "pause",
            Text = scope:Computed(function(use)
                return if use(props.Paused) then "Resume demo" else "Pause demo"
            end)
        },
        { Name = "TestLeak", Action = "leak", Text = "Test enemy near exit" }
    }
    for index, action in actions do
        buttons[index] = scope:PrimaryButton({
            Name = action.Name,
            Size = UDim2.new(1, 0, 0, 34),
            Position = UDim2.new(),
            AnchorPoint = Vector2.zero,
            Text = action.Text,
            TextSize = 16,
            LayoutOrder = index + 2,
            [OnEvent("Activated")] = function()
                props.OnAction(action.Action)
            end
        })
    end
    -- The shared button doesn't expose Modal; keep Studio demo controls clickable.
    buttons[1].Modal = true

    return scope:ThemedBlock({
        Name = "PlaytestControls",
        Theme = "DarkGray",
        Size = UDim2.fromOffset(270, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(1, -16, 0, 64),
        AnchorPoint = Vector2.new(1, 0),
        Padding = UDim.new(0, 6),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8)
            },
            scope:StyledTextLabel({
                Size = UDim2.new(1, 0, 0, 28),
                Text = scope:Fallback(props.Status, "Preparing demo"),
                TextSize = 13,
                TextWrapped = true,
                LayoutOrder = 1
            }),
            scope:StyledTextLabel({
                Size = UDim2.new(1, 0, 0, 40),
                Text = scope:Fallback(props.GuideStatus, "Guide waiting for the match to start"),
                TextSize = 13,
                TextWrapped = true,
                LayoutOrder = 2
            }),
            buttons
        }
    })
end
