local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local FishingRanks = Dependencies.Information.FishingRodInfo.FishingRanks

local Block = require(Package.Components.Base.Block)
local FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
local Components = {
    Bar = require(Package.Components.Base.Bar),
    Slot = require(Package.Components.Base.Slot),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Offset = require(Package.Components.Base.Offset),
    Stroke = require(Package.Components.Base.Stroke),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    RawModelViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.RawModel),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    WaterBackground = require(Package.Components.Decals.WaterBackground),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    FishingCharacter = require(Package.Components.Fishing.FishingMenu.FishingCharacter),
    FishingRankBanner = require(Package.Components.Fishing.FishingMenu.FishingRankBanner)
}

type Properties = Block.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>
    },
    FishingStates: FishingProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,

    ItemWidth = 320,
    ItemPadding = 160
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local fishingStates = props.FishingStates
    local fishingRod =
        scope:TKeyOf(fishingStates.FishingRodInventory, { fishingStates.EquippedRodID, "Asset" }, "NormalRod")

    -- Styling
    local gradient = props.Gradient
    local _primaryColor = scope:KeyOf(gradient, "Keypoints", 2, "Value")
    local intro = scope:Intro(12)
    local deviceScale = scope:DeviceScale()

    -- Scroller
    local canvasPosition = scope:Value(Vector2.zero)
    local viewportSize = scope:ViewportSize()
    local _viewportInset = scope:ViewportInset()
    local _selectedIndex = scope:Value(1)
    local itemCount = Utils.Table.Count(FishingRanks.Ranks)

    local function getFocusedIndex()
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local deviceScale = peek(deviceScale)
        local currentPosition = peek(canvasPosition) or Vector2.zero
        local currentX = currentPosition.X

        return math.round(currentX / (itemWidth + itemPadding) / deviceScale)
    end
    local function getIndexPosition(index: number): number
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local deviceScale = peek(deviceScale)
        return index * (itemWidth + itemPadding) * deviceScale
    end
    local function getVisibleItemCount()
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local viewportSize = peek(viewportSize) or Vector2.zero
        local deviceScale = peek(deviceScale)
        return math.floor(viewportSize.X / (itemWidth + itemPadding) / deviceScale) - 2
    end
    local function incrementIndex(increment: number)
        local itemWidth = props.ItemWidth
        local itemPadding = props.ItemPadding
        local deviceScale = peek(deviceScale)
        local currentIndex = getFocusedIndex()
        local x = math.clamp(
            getIndexPosition(currentIndex + increment),
            0,
            getIndexPosition(itemCount - getVisibleItemCount() / 2)
        )
        canvasPosition:set(Vector2.new(x, 0))
    end
    local function setFocusedIndex(index: number)
        local x = getIndexPosition(index)
        canvasPosition:set(Vector2.new(x, 0))
    end

    -- Functions
    local function onClaimAll() end

    scope:PlaySound("OpenMilestones")

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 48),

        Content = {
            scope:New "UIPadding" {
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), false)
            },
            Milestones = scope:StyledVirtualScroller({
                Size = UDim2.new(1, 0, 1, 0),
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                ScrollBarThickness = 16,
                CanvasPosition = canvasPosition,

                ItemHeight = props.ItemWidth,
                ItemPadding = props.ItemPadding,
                ItemCount = itemCount,

                PaddingLeft = UDim.new(0, 120),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 120), false),

                RenderItem = function(scope: typeof(scope), index: number)
                    local intro = scope:Intro(12)

                    return scope:New "Frame" {
                        Size = UDim2.new(0, 320, 1, 0),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:FishingRankBanner({
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                FishingRank = index,
                                Gradient = gradient,
                                Disabled = scope:IsLessThan(fishingStates.Rank, index)
                            })
                        }
                    }
                end
            })
        }
    }))
end
