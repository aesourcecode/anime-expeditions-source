--[[

EventPresentation

Renders event icons without importing their tooltip. The public icon supplies its default
loader, while tooltip previews use this presentation directly.

--]]

-- Initializes package dependencies before any processor or component module loads
require("../../Dependencies")
const Fusion = require("@packages/Fusion")
const Keys = require("../../Keys")
const State = require("../../State")
const Utils = require("../../Utils")
const Children = Fusion.Children
const innerScope = Fusion.innerScope

const EventProcessor = require("../Processors/Event")
const Frame = require("../Base/Frame")
const Image = require("../Base/Image")
const Components = {
    Frame = Frame,
    Image = Image,
    Sizeless = require("../Base/Sizeless"),
    GradientShine = require("../Effects/GradientShine"),
    ThrottledModel = require("../Base/ThrottledModel"),
    EventProcessor = EventProcessor
}

export type Properties = {
    Active: index<Image.Properties, "Active">,
    AnchorPoint: index<Frame.Properties, "AnchorPoint">,
    AutomaticSize: index<Frame.Properties, "AutomaticSize">,
    BackgroundColor3: index<Frame.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<Frame.Properties, "BackgroundTransparency">,
    ClipsDescendants: index<Frame.Properties, "ClipsDescendants">,
    DirectChildren: Fusion.Child?,
    Event: (Fusion.UsedAs<string> | Fusion.UsedAs<string?>)?,
    EventId: index<EventProcessor.Properties, "EventId">?,
    EventStates: EventProcessor.State?,
    GradientRotation: index<Image.Properties, "GradientRotation">,
    GradientTransparency: index<Image.Properties, "GradientTransparency">,
    HasTooltip: boolean?,
    Image: index<Image.Properties, "Image">,
    ImageColor3: index<Image.Properties, "ImageColor3">,
    ImageGradient: index<Image.Properties, "ImageGradient">,
    ImageHeight: index<Image.Properties, "ImageHeight">,
    ImageOffset: index<Image.Properties, "ImageOffset">,
    ImageRectOffset: Fusion.UsedAs<Vector2>?,
    ImageRectSize: Fusion.UsedAs<Vector2>?,
    ImageScale: index<Image.Properties, "ImageScale">,
    ImageTransparency: index<Image.Properties, "ImageTransparency">,
    ImageWidth: index<Image.Properties, "ImageWidth">,
    InputSink: index<Frame.Properties, "InputSink">,
    Interactable: index<Frame.Properties, "Interactable">,
    IntroSpring: Fusion.UsedAs<number>?,
    LayoutOrder: index<Frame.Properties, "LayoutOrder">,
    MirrorXAxis: index<Image.Properties, "MirrorXAxis">,
    MirrorYAxis: index<Image.Properties, "MirrorYAxis">,
    Name: index<Image.Properties, "Name">,
    OnContentConstructed: ((Fusion.Scope, Fusion.Child) -> ())?,
    Parent: Fusion.UsedAs<Instance?>?,
    Position: index<Frame.Properties, "Position">,
    RandomMirroring: index<Image.Properties, "RandomMirroring">,
    Rotation: index<Frame.Properties, "Rotation">,
    ScaleType: index<Image.Properties, "ScaleType">,
    Shining: Fusion.UsedAs<boolean>?,
    Size: index<Frame.Properties, "Size">,
    SizeConstraint: index<Frame.Properties, "SizeConstraint">,
    SliceCenter: index<Image.Properties, "SliceCenter">,
    SliceScale: index<Image.Properties, "SliceScale">,
    TileSize: index<Image.Properties, "TileSize">,
    Visible: index<Frame.Properties, "Visible">,
    ZIndex: index<Frame.Properties, "ZIndex">,
    [any]: any
}
export type TooltipFactory = (Fusion.Scope, EventProcessor.State) -> Fusion.Child
const DefaultProperties = {
    ImageTransparency = 0
}

return function(outerScope: Fusion.Scope, properties: Properties, loadTooltip: (() -> TooltipFactory)?)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, properties)

    const intro = props.IntroSpring or 1
    const eventStates = props.EventStates or scope:EventProcessor(props)
    const imageTransparency = scope:Lerp(1, props.ImageTransparency, intro)

    return scope:Frame(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip] or (props.HasTooltip and loadTooltip and scope:Computed(function(
            _use,
            scope: typeof(scope)
        )
            const createTooltip = loadTooltip()
            return createTooltip(scope, eventStates)
        end)),

        [Children] = {
            props.DirectChildren,

            Icon = scope:Image(Utils.merge(props, {
                Size = UDim2.fromScale(3 / 2, 3 / 2),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = scope:Fallback(eventStates.Icon, ""),
                ImageTransparency = imageTransparency
            }))
        }
    }))
end
