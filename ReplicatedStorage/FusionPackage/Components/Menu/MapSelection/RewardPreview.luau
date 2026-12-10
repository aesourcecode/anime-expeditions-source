local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MapProcessor = require(Package.Components.Processors.Map)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Stroke = require(Package.Components.Base.Stroke),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Block = require(Package.Components.Base.Block),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    MapProcessor = require(Package.Components.Processors.Map),
    MergedRewards = require(Package.Components.Processors.MergedRewards)
}

type Properties = ThemedBlock.Properties & MapProcessor.Properties & {
    MapStates: MapProcessor.State?,
    SlotSize: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, -96, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0.5,
    CornerRadius = UDim.new(0, 8),

    Theme = "Black",
    StrokeThickness = 3,
    SlotSize = 80,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 8),
    Wraps = true,

    Difficulty = "Normal",
    Gamemode = "Story",

    HiddenRewards = {
        PlayerEXP = true,
        UnitEXP = true,
        Gem = true,
        Gold = true
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local mapStates: MapProcessor.State = props.MapStates or scope:MapProcessor(props)
    local rewards = scope:Computed(function(use, scope: typeof(scope))
        local map = use(mapStates.MapName)
        local gamemode = use(mapStates.Gamemode) or use(props.Gamemode)
        local output, assetDict = {}, {}

        for _, entry in Dependencies.Information.StageDrops.Entries do
            if props.HiddenRewards[entry.Asset] or assetDict[entry.Asset] then
                continue
            end
            if entry.Gamemode ~= gamemode and (gamemode ~= "Story" or entry.Gamemode ~= "Mastery") then
                continue
            end
            if entry.MapName ~= map then
                continue
            end

            table.insert(output, entry)
            assetDict[entry.Asset] = true
        end
        return output
    end)

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:ForPairs(scope:StableKeys(rewards), function(use, scope: typeof(scope), index: number)
                local rewardEntry = scope:KeyOf(rewards, index)

                return index,
                    scope:Slot({
                        Asset = scope:KeyOf(rewardEntry, "Asset"),
                        DisplayType = "Textless",
                        PreviewRange = true,
                        LayoutOrder = index,

                        [Children] = scope:New "UIScale" {
                            Scale = scope:Computed(function(use)
                                local slotSize = use(props.SlotSize) or 80
                                return slotSize / 100
                            end)
                        }
                    })
            end)
        }
    }))
end
