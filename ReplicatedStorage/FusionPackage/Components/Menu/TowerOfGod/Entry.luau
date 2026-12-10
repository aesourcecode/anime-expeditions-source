local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Menu = require(Package.Components.Base.Menu),
    Image = require(Package.Components.Base.Image),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    UnitViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    MilestoneRewards = require(Package.Components.Base.ScrollingFrame.MilestoneRewards),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    SkyBackground = require(Package.Components.Menu.MapSelection.Background),
    MapButton = require(Package.Components.Menu.MapSelection.MapButton),
    RewardPreview = require(Package.Components.Menu.MapSelection.RewardPreview),
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu),
    TowerSegment = require(Package.Components.Menu.TowerOfGod.TowerSegment),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ModeButton = require(Package.Components.Menu.TowerOfGod.ModeButton)
}

type Properties = StyledBlock.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>,
        SelectedFloor: Fusion.Value<string>,
        SelectedMode: Fusion.Value<string>
    },
    TournamentStates: TournamentProcessor.State,
    Intro: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Gamemode = "TowerOfGod",
    Theme = "Outlined",
    Active = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    Actions.TournamentRequestEnter()

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates
    local tournamentStates = props.TournamentStates
    local clearedFloor = tournamentStates.HighestScore
    local currentFloor = scope:Computed(function(use)
        local clearedFloor = use(clearedFloor) or 0
        return clearedFloor + 1
    end)

    local milestoneRewards = scope:TKeyOf(tournamentStates.Data, { "Milestones" }, {})
    local processedRewards = scope:Computed(function(use)
        local milestoneRewards = use(milestoneRewards)
        local output = {}

        for index, milestoneInfo in milestoneRewards do
            output[milestoneInfo.Floor] = milestoneInfo.Rewards
        end
        return output
    end)
    local _orderedMilestones = scope:OrderedKeys(processedRewards)

    local featuredUnit = scope:TKeyOf(processedRewards, { 50, 1, "Asset" })
    local unitStates = scope:UnitProcessor({
        Asset = featuredUnit
    })

    -- Styling
    local gradient = props.Gradient
    local intro = props.Intro or scope:Intro(6)
    local _guiInset = scope:GuiInset()
    local _deviceScale = scope:Fallback(props.UIScale, scope:DeviceScale())

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 8),

        Content = {
            scope:New "UIPadding" {
                PaddingRight = scope:InsetPadding("Right", UDim.new(), true)
            },
            Maps = scope:VirtualScroller({
                Size = UDim2.new(1, 0, 1, -8),
                BackgroundTransparency = 1,
                ScrollBarImageColor3 = props.ScrollBarImageColor3 or Colors.Black,
                ScrollBarThickness = 16,
                ClipsDescendants = false,

                ItemHeight = 720,
                ItemPadding = -240,
                ItemCount = currentFloor,
                RenderPadding = 1,

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local floorIndex = scope:Computed(function(use)
                        local currentFloor = use(currentFloor) or 0
                        local index = use(index) or 1
                        return currentFloor - index + 1
                    end)
                    local isLocked = scope:IsGreaterThan(floorIndex, currentFloor)
                    local isCurrent = scope:IsEqual(floorIndex, currentFloor)
                    local isLast = scope:IsEqual(floorIndex, 1)

                    return scope:Block({
                        Size = UDim2.new(1, 0, 0, 720),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        ZIndex = index,

                        [Children] = scope:TowerSegment({
                            Size = UDim2.fromOffset(952, 720),
                            Floor = floorIndex,
                            Gradient = gradient,
                            Current = isCurrent,
                            Locked = isLocked,

                            [OnEvent("Activated")] = function()
                                menuStates.SelectedFloor:set(peek(floorIndex))
                            end,

                            Styling = {
                                Top = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isCurrent) then
                                        return scope:TowerSegment({
                                            Size = UDim2.fromScale(1, 1),
                                            Position = UDim2.fromOffset(0, -720 + 300),
                                            Locked = true,
                                            ZIndex = scope:Computed(function(use)
                                                local index = use(index) or 0
                                                return index - 1
                                            end),
                                            Interactable = false
                                        })
                                    end
                                end),
                                Bottom = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isLast) then
                                        return scope:ForPairs(
                                            table.create(4, true),
                                            function(use, scope: typeof(scope), bottomIndex: number)
                                                return bottomIndex,
                                                    scope:TowerSegment({
                                                        Size = UDim2.fromScale(1, 1),
                                                        Position = UDim2.new(0, 0, bottomIndex, -300 * bottomIndex),
                                                        Locked = true,
                                                        ZIndex = scope:Computed(function(use)
                                                            local index = use(index) or 0
                                                            return index + bottomIndex
                                                        end),
                                                        Interactable = false
                                                    })
                                            end
                                        )
                                    end
                                end)
                            }
                        })
                    })
                end,
                [Children] = scope:New "UIPadding" {
                    PaddingTop = scope:Lerp(UDim.new(0, -200), UDim.new(0, 200), intro),
                    PaddingRight = UDim.new(0, 64)
                }
            })
        },
        [Children] = scope:New "UIFlexItem" {
            FlexMode = Enum.UIFlexMode.Fill
        }
    }))
end
