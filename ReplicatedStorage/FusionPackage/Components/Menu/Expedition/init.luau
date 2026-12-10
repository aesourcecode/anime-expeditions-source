local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Checkered = require(Package.Components.Patterns.Checkered),
    LockCamera = require(Package.Components.Camera.LockCamera),
    PayloadViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Payload),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    PayloadProcessor = require(Package.Components.Processors.Asset.Payload),
    MapButton = require(Package.Components.Menu.Expedition.MapButton),
    SelectButton = require(Package.Components.Menu.MapSelection.SelectButton),
    MatchmakingButton = require(Package.Components.Menu.MapSelection.MatchmakingButton)
}

type Properties = {
    Page: Fusion.UsedAs<string>?,
    Parent: Fusion.Child?,

    OnSelect: (Types.QueueData) -> (),
    OnMatchmake: (Types.QueueData) -> (),
    OnClose: () -> (),
    [any]: any
}
local DefaultProperties = {
    Page = "Entry",
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local maps = Dependencies.Information.Maps:GetOrderedMaps("Expedition")
    local menuStates = {
        SelectedPage = scope:Value(peek(props.Page) or DefaultProperties.Page),
        SelectedMap = scope:GetState("SelectedMap"),
        DifficultyLevel = scope:Value(1)
    }
    local mapStates = scope:QueueDataProcessor({
        Gamemode = "Expedition",
        MapName = menuStates.SelectedMap,
        DifficultyLevel = menuStates.DifficultyLevel
    })
    local pageConstructor = scope:ChildOf(script, menuStates.SelectedPage)

    if not peek(menuStates.SelectedMap) then
        menuStates.SelectedMap:set(maps[1])
    end

    -- Styling
    local _intro = scope:Intro(6)
    local gradient = mapStates.GamemodeGradient
    local deviceScale = scope:DeviceScale()

    -- Actions

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = {
                scope:New "UIScale" {
                    Scale = deviceScale
                },
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill,
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                },
                Content = scope:Construct(
                    pageConstructor,
                    Utils.merge(props, {
                        MenuStates = menuStates,
                        MapStates = mapStates
                    })
                )
            }
        })
    })
end
