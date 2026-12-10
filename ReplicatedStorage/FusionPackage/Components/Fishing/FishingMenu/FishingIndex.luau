local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

const _SLOTS_PER_ROW = 5
local MapFish

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Offset = require(Package.Components.Base.Offset),
    Stroke = require(Package.Components.Base.Stroke),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    WaterBackground = require(Package.Components.Decals.WaterBackground),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    FishingAssetWindow = require(Package.Components.Fishing.FishingMenu.FishingAssetWindow),
    FishingIndexSlot = require(Package.Components.Fishing.FishingMenu.FishingIndexSlot),
    DragonShine = require(Package.Components.Effects.DragonShine)
}

type Properties = Block.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>
    }
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

local function getMapData(mapName: string)
    if mapName == "Lobby" then
        return {
            ProgressionIndex = -2,
            MapType = "Story"
        }
    elseif mapName == "Summer2026Event" then
        return {
            ProgressionIndex = -1,
            MapType = "Story"
        }
    end
    return Dependencies.Information.Maps:GetMapData(nil, mapName)
end

local function getMapFish(): { [string]: { string } }
    if not MapFish then
        local Items = Dependencies.Information.Items
        MapFish = {}

        for itemName, itemInfo in Items do
            if itemInfo.SubType ~= "Fish" then
                continue
            end

            local maps = itemInfo.Maps
            if not maps then
                continue
            end

            for _, mapName in maps do
                if not MapFish[mapName] then
                    MapFish[mapName] = {}
                end

                table.insert(MapFish[mapName], itemName)
            end
        end

        for _, fishList in MapFish do
            table.sort(fishList, function(a, b)
                local infoA, infoB = Items[a], Items[b]
                local rarityA, rarityB = infoA.Rarity, infoB.Rarity
                local rarityOrderA = table.find(Dependencies.Information.OrderedRarities, rarityA) or -1
                local rarityOrderB = table.find(Dependencies.Information.OrderedRarities, rarityB) or -1

                if rarityOrderA ~= rarityOrderB then
                    return rarityOrderA < rarityOrderB
                end
                return a < b
            end)
        end
    end
    return MapFish
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local selectedAsset = scope:Value()
    local mapFish = getMapFish()
    local fishIndexData = scope:TKeyOf(Dependencies.PlayerData, { "Index", "Fish" }, {})

    local orderedMaps = scope:Computed(function(use)
        local output = Utils.Table.Keys(mapFish)
        table.sort(output, function(a, b)
            local infoA = getMapData(a)
            local infoB = getMapData(b)

            local gamemodeA, gamemodeB = infoA.MapType, infoB.MapType
            if gamemodeA ~= gamemodeB then
                return gamemodeA == "Story"
            end

            local indexA = infoA.ProgressionIndex or 1
            local indexB = infoB.ProgressionIndex or 1
            if indexA ~= indexB then
                return indexA < indexB
            end

            local displayNameA = Dependencies.Information.Maps:GetMapDisplayName(a)
            local displayNameB = Dependencies.Information.Maps:GetMapDisplayName(b)
            if displayNameA ~= displayNameB then
                return displayNameA < displayNameB
            end
            return a < b
        end)
        return output
    end)

    -- Styling
    local gradient = Colors.Gradients.Fishing
    local intro = scope:Intro(12)
    local assetIntro = scope:Intro(12, 0.5)
    local assetWindow = scope:Value()

    scope:Observer(selectedAsset):onChange(function()
        assetIntro:setPosition(0)

        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,

            Gradient = gradient,
            Lifetime = 1,
            Rotation = 45,
            CornerRadius = Constants.CornerRadius.Block,
            Parent = assetWindow
        })
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 24),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 32),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), false),
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), false)
            },
            Fish = scope:Offset({
                Size = UDim2.fromScale(1, 1),
                OffsetPosition = scope:Lerp(UDim2.fromOffset(0, 64), UDim2.new(), intro),

                Content = scope:StyledScrollingFrame({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    ScrollBarImageColor3 = Colors.PaperShadow,
                    StyledBlockConstructor = Components.ThemedBlock,
                    Theme = "Paper",
                    HasDecal = true,
                    CornerRadius = UDim.new(),
                    FillDirection = Enum.FillDirection.Horizontal,
                    PaddingLeft = UDim.new(0, 24),
                    PaddingRight = UDim.new(0, 24),
                    PaddingTop = UDim.new(0, 24),
                    PaddingBottom = UDim.new(0, 24),
                    Padding = UDim.new(0, 12),
                    Wraps = true,

                    Content = {
                        scope:ForPairs(
                            orderedMaps,
                            function(use, scope: typeof(scope), mapIndex: number, mapName: string)
                                local mapDisplayName = Dependencies.Information.Maps:GetMapDisplayName(mapName)
                                local fishList = mapFish[mapName]
                                local layoutOrder = mapIndex * 100

                                local indexedCount = scope:Computed(function(use)
                                    local fishIndexData = use(fishIndexData)
                                    local output = 0

                                    for _, fishName in fishList do
                                        local indexData = fishIndexData[fishName]
                                        local isIndexed = indexData and indexData.Obtained
                                        if isIndexed then
                                            output += 1
                                        end
                                    end
                                    return output
                                end)

                                return mapIndex,
                                    {
                                        scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
                                            LayoutOrder = layoutOrder,

                                            [Children] = {
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = mapDisplayName,
                                                    TextSize = 32,
                                                    TextColor3 = Colors.PaperShadow,
                                                    StrokeThickness = 0
                                                }),
                                                scope:ThemedBlock({
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                    Theme = "Color",
                                                    BackgroundColor3 = Colors.PaperShadow,
                                                    BackgroundTransparency = 0,
                                                    Padding = UDim.new(0, 6),
                                                    LayoutOrder = 10,

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 4),
                                                            PaddingBottom = UDim.new(0, 4),
                                                            PaddingLeft = UDim.new(0, 8),
                                                            PaddingRight = UDim.new(0, 8)
                                                        },
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = scope:Computed(function(use)
                                                                local indexedCount = use(indexedCount)
                                                                local totalCount = #fishList
                                                                return `{indexedCount}/{totalCount} Caught`
                                                            end),
                                                            TextSize = 18,
                                                            TextColor3 = Colors.PaperHighlight,
                                                            StrokeThickness = 0,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.ExtraBold
                                                            )
                                                        })
                                                    }
                                                })
                                            }
                                        }),
                                        scope:ThemedDivider({
                                            Theme = "Dotted",
                                            ImageColor3 = Colors.PaperShadow,
                                            LayoutOrder = layoutOrder + 1
                                        }),
                                        scope:ForPairs(fishList, function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            assetName: string
                                        )
                                            local isSelected = scope:IsEqual(selectedAsset, assetName)

                                            if mapIndex == 1 and index == 1 then
                                                selectedAsset:set(assetName)
                                            end

                                            return index,
                                                scope:FishingIndexSlot({
                                                    Size = UDim2.fromOffset(120, 120),
                                                    Asset = assetName,
                                                    Selected = isSelected,
                                                    LayoutOrder = layoutOrder + 1 + index,

                                                    [OnEvent("Activated")] = function()
                                                        selectedAsset:set(assetName)
                                                    end
                                                })
                                        end)
                                    }
                            end
                        )
                    },
                    Styling = {
                        scope:UIShadow({
                            BlurRadius = UDim.new(0, 32),
                            Color = Colors.WaterShadow
                        })
                    }
                }),
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(1080, math.huge)
                    }
                }
            }),
            SelectionInfo = scope:FishingAssetWindow({
                Size = UDim2.new(0, 480, 1, 0),
                Asset = selectedAsset,
                Gradient = gradient,
                LayoutOrder = 10
            })
        }
    }))
end
