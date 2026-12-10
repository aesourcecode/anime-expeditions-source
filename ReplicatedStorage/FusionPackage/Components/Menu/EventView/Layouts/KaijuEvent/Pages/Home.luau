local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UI = require(script.Parent.Parent.UI)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local Layout = UI.Layout

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription)
}

export type Properties = {
    EventStates: EventProcessor.State,
    Data: {
        Kafka: string,
        Edward: string,
        Alphonse: string,
        Result: string,
        Capsule: string,
        MapPreview: Fusion.UsedAs<string?>?
    },
    Gradient: Fusion.UsedAs<ColorSequence>,
    UIScale: Fusion.UsedAs<number>?,
    Preview: boolean?,
    Navigate: (pageKey: string) -> (),
    Request: (actionName: string, callback: (() -> ())?) -> ()
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = innerScope(parentScope, Fusion, State, UI, Components)
    local eventStates = props.EventStates

    return scope:New "Frame" {
        Name = "Home",
        Size = UDim2.fromOffset(1280, 700),
        BackgroundTransparency = 1,
        [Children] = {
            Edward = scope:StageUnit({
                Asset = props.Data.Edward,
                UIScale = props.UIScale,
                Position = UDim2.fromOffset(220, 340),
                Size = UDim2.fromOffset(640, 640),
                Distance = 5.8,
                Rotation = 0.16,
                Scale = 0.8
            }),
            Alphonse = scope:StageUnit({
                Asset = props.Data.Alphonse,
                UIScale = props.UIScale,
                Position = UDim2.fromOffset(580, 340),
                Size = UDim2.fromOffset(640, 640),
                Distance = 6.1,
                Rotation = -0.12,
                Scale = 0.78
            }),
            Kafka = scope:StageUnit({
                Asset = props.Data.Kafka,
                UIScale = props.UIScale,
                Position = UDim2.fromOffset(1020, 340),
                Size = UDim2.fromOffset(640, 640),
                Distance = 6.7,
                Rotation = -0.16,
                Scale = 0.82
            }),
            Briefing = scope:StyledEventDescription({
                EventStates = eventStates,
                Size = UDim2.fromOffset(Layout.Width, 0),
                Position = UDim2.fromOffset(Layout.Margin, Layout.Top),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextSize = 20,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            }),
            Brothers = scope:Tray({
                Neutral = true,
                Size = UDim2.fromOffset(Layout.LeftWidth, 86),
                Position = UDim2.fromOffset(Layout.Margin, Layout.Bottom - 86),
                Content = scope:Block({
                    Size = UDim2.new(1, -32, 0, 0),
                    Position = UDim2.fromOffset(Layout.Inset, 12),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 16),

                    [Children] = {
                        scope:AssetIdentity({
                            Asset = props.Data.Edward,
                            Size = UDim2.new(0.5, -8, 0, 0)
                        }),
                        scope:AssetIdentity({
                            Asset = props.Data.Alphonse,
                            Size = UDim2.new(0.5, -8, 0, 0),
                            LayoutOrder = 10
                        })
                    }
                })
            }),
            Featured = scope:Tray({
                Neutral = true,
                Size = UDim2.fromOffset(Layout.RightWidth, 86),
                Position = UDim2.fromOffset(Layout.RightX, Layout.Bottom - 86),
                Content = scope:AssetIdentity({
                    Asset = props.Data.Kafka,
                    Size = UDim2.new(1, -32, 0, 0),
                    Position = UDim2.fromOffset(Layout.Inset, 12)
                })
            })
        }
    }
end
