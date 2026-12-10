local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local Components = {
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer)
}

return function(parentScope: Fusion.Scope, props)
    local scope = Fusion.innerScope(parentScope, Fusion, State, Components)
    local gradient = props.EventStates.Gradient
    return scope:New "Frame" {
        Name = "EventIdentity",
        Size = UDim2.fromOffset(1280, 124),
        BackgroundTransparency = 1,
        [Children] = {
            Title = scope:FlowLabel({
                Name = "Wordmark",
                Size = UDim2.new(),
                Position = UDim2.new(0.5, 0, 0, 43),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.XY,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Text = props.EventStates.DisplayName,
                TextSize = 76,
                FontFace = Font.fromEnum(Enum.Font.FredokaOne),
                TextGradient = gradient,
                GradientRotation = 90,
                StrokeThickness = 5,
                [Children] = scope:Sizeless({
                    [Children] = {
                        LeftSparkles = scope:SparkleDecal({
                            Size = UDim2.fromOffset(80, 80),
                            Position = UDim2.fromScale(0, 0.5),
                            AnchorPoint = Vector2.new(1, 0.5),
                            MirrorYAxis = true,

                            [Children] = scope:New "UIGradient" { Color = gradient, Rotation = 90 }
                        }),
                        RightSparkles = scope:SparkleDecal({
                            Size = UDim2.fromOffset(80, 80),
                            Position = UDim2.fromScale(1, 0.5),
                            AnchorPoint = Vector2.new(0, 0.5),
                            MirrorXAxis = true,
                            MirrorYAxis = true,

                            [Children] = scope:New "UIGradient" { Color = gradient, Rotation = 90 }
                        })
                    }
                })
            }),
            Schedule = scope:Block({
                Size = UDim2.fromOffset(1280, 44),
                Position = UDim2.fromOffset(0, 86),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                [Children] = scope:EventTimer({
                    EventStates = props.EventStates,
                    TextSize = 22,
                    Gradient = gradient
                })
            })
        }
    }
end
