local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Design = require(script.Parent.Parent.Design)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon = require(Package.Components.Icons.Icon_26px)
}

return function(scope, props)
    local scope = innerScope(scope, Fusion, State, Design.Components, Components)
    local steps = {}
    for index, step in
        {
            {
                "Defend Both Paths",
                "Monsters and homunculi approach from separate lanes.",
                Images.Icons_26px.Shield
            },
            {
                "Watch the Clash",
                "Enemies that meet can combine into stronger merged monsters.",
                Images.Icons_26px.DualSwords
            },
            {
                "Look for a Rift",
                "After a victory, a rift may appear. The host can lead the team inside.",
                Images.Icons_26px.Portal
            }
        }
    do
        steps[index] = scope:Surface({
            Size = UDim2.fromOffset(568, 116),
            Position = UDim2.fromOffset(692, 64 + (index - 1) * 134),
            Gradient = props.Gradient,
            Content = {
                scope:Icon({
                    Icon = step[3],
                    Size = UDim2.fromOffset(38, 38),
                    Position = UDim2.fromOffset(20, 35)
                }),
                scope:Text({
                    Text = step[1],
                    TextSize = 28,
                    Size = UDim2.fromOffset(458, 36),
                    Position = UDim2.fromOffset(80, 12)
                }),
                scope:Text({
                    Text = step[2],
                    TextSize = 18,
                    Body = true,
                    TextWrapped = true,
                    Size = UDim2.fromOffset(458, 52),
                    Position = UDim2.fromOffset(80, 48),
                    Color = Color3.fromRGB(207, 226, 252)
                })
            }
        })
    end

    return scope:Frame({
        Size = UDim2.fromScale(1, 1),
        [Children] = {
            scope:Unit({
                Asset = props.Data.PreviewModels.Edward,
                Size = UDim2.fromOffset(410, 480),
                Position = UDim2.fromOffset(-15, 8),
                Rotation = 0.15,
                Zoom = 1.02
            }),
            scope:Unit({
                Asset = props.Data.PreviewModels.Alphonse,
                Size = UDim2.fromOffset(420, 520),
                Position = UDim2.fromOffset(265, -16),
                Rotation = -0.2,
                Zoom = 1.05
            }),
            scope:Surface({
                Size = UDim2.fromOffset(556, 104),
                Position = UDim2.fromOffset(42, 470),
                Gradient = props.Gradient,
                Content = {
                    scope:Text({
                        Text = "Monster Clash",
                        TextSize = 36,
                        Size = UDim2.fromOffset(508, 44),
                        Position = UDim2.fromOffset(24, 12)
                    }),
                    scope:Text({
                        Text = "Hard Difficulty  ·  Up to 4 Players",
                        Body = true,
                        TextSize = 19,
                        Size = UDim2.fromOffset(508, 30),
                        Position = UDim2.fromOffset(24, 56)
                    })
                }
            }),
            steps,
            scope:Text({
                Text = "Win stages and complete missions to earn event currency.",
                Body = true,
                TextSize = 18,
                TextWrapped = true,
                Size = UDim2.fromOffset(548, 48),
                Position = UDim2.fromOffset(702, 466)
            }),
            scope:PrimaryButton({
                Text = "Choose Stage",
                TextSize = 27,
                Icon = Images.Icons_26px.DualSwords,
                Size = UDim2.fromOffset(568, 62),
                Position = UDim2.fromOffset(692, 528),
                AnchorPoint = Vector2.zero,
                Gradient = props.Gradient,
                Disabled = props.EventStates.IsInactive,
                [OnEvent("Activated")] = function()
                    props.OnAction("Choose Stage", Actions.PromptEventStages)
                end
            })
        }
    })
end
