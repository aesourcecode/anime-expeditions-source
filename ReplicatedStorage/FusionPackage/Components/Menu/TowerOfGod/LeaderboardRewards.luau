local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    RewardProcessor = require(Package.Components.Processors.Reward),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel)
}

type Properties = StyledVirtualScroller.Properties & {
    TournamentStates: TournamentProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    ScrollBarThickness = 8,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    LayoutOrder = 10,

    ItemPadding = 8,
    ItemHeight = 110 + 18 + 4
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local tournamentStates = props.TournamentStates

    local typeDisplayNames = {
        GlobalTop = "Global Top %i",
        Top = "Top %i",
        Percentile = "Top %i%%",
        HighestScore = "Floor %i"
    }
    local orderedRewardBrackets = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(tournamentStates.Rewards) or {}
        local output = {}

        for _, rankingType in { "GlobalTop", "Top", "Percentile", "HighestScore" } do
            local typeRewards = rewards[rankingType] or {}
            local displayName = typeDisplayNames[rankingType] or rankingType

            for index, rewardInfo in typeRewards do
                local bracketName

                if rewardInfo.MinPercent then
                    local displayValue = 100 - rewardInfo.MinPercent
                    bracketName = string.format(displayName, displayValue)
                else
                    bracketName = string.format(displayName, rewardInfo.Rank or rewardInfo.Score)
                end

                table.insert(output, {
                    BracketName = bracketName,
                    Rewards = rewardInfo.Rewards
                })
            end
        end
        return output
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient or tournamentStates.Gradient

    return scope:StyledVirtualScroller(Utils.merge(props, {
        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
        ItemCount = scope:Length(orderedRewardBrackets),

        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            local bracketInfo = scope:KeyOf(orderedRewardBrackets, index)
            local bracketName = scope:KeyOf(bracketInfo, "BracketName")
            local rewards = scope:KeyOf(bracketInfo, "Rewards")

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 110 + 18 + 4),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 4),

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = bracketName,
                        TextSize = 18,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:BlackVirtualScroller({
                        Rewards = rewards,
                        ItemHeight = 72,
                        SlotSize = 64,

                        ScrollingDirection = Enum.ScrollingDirection.X,
                        Padding = UDim.new(0, 4),
                        ScrollingFrameConstructor = Components.RewardScroller,
                        LayoutOrder = 10
                    })
                }
            })
        end
    }))
end
