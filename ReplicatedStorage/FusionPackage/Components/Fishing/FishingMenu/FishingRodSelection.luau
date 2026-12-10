local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    RawModelViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.RawModel),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    WaterBackground = require(Package.Components.Decals.WaterBackground),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    FishingAssetWindow = require(Package.Components.Fishing.FishingMenu.FishingAssetWindow),
    FishingIndexSlot = require(Package.Components.Fishing.FishingMenu.FishingIndexSlot),
    FishingCharacter = require(Package.Components.Fishing.FishingMenu.FishingCharacter),
    DragonShine = require(Package.Components.Effects.DragonShine)
}

type Properties = Block.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>
    },
    FishingStates: FishingProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local fishingStates = props.FishingStates
    local fishingRods = Dependencies.Information.FishingRods

    local displayedRods = scope:Computed(function(use)
        local fishingRodInventory = use(fishingStates.FishingRodInventory)
        local output = table.clone(fishingRodInventory)
        local ownedRods = {}

        for assetId, assetData in fishingRodInventory do
            ownedRods[assetData.Asset] = true
        end
        for assetName in fishingRods do
            if ownedRods[assetName] then
                continue
            end

            output[assetName] = { Asset = assetName, Preview = true }
        end
        return output
    end)

    local sortedRods = scope:AssetSorter({
        Assets = displayedRods
    })
    local selectedAssetId = scope:Value(peek(sortedRods)[1])
    local assetData = scope:TKeyOf(displayedRods, { selectedAssetId })
    local assetStates = scope:AssetDataProcessor({ ID = selectedAssetId, Data = assetData })
    local isPreview = scope:TKeyOf(assetData, { "Preview" })

    -- Styling
    local gradient = Colors.Gradients.Fishing
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 2, "Value")

    local intro = scope:Intro(12)
    local assetIntro = scope:Intro(12, 0.5)
    local assetWindow = scope:Value()

    scope:Observer(selectedAssetId):onChange(function()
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
            Fish = scope:StyledVirtualScroller({
                ScrollBarImageColor3 = primaryColor,
                StyledBlockConstructor = Components.ThemedBlock,
                Theme = "DarkWater",
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),

                ItemPadding = 8,
                ItemHeight = 100,
                ItemWidth = 100,
                ItemCount = scope:Length(displayedRods),

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local assetId = scope:KeyOf(sortedRods, index)
                    local assetData = scope:KeyOf(displayedRods, assetId)
                    local isSelected = scope:IsEqual(selectedAssetId, assetId)
                    local isPreview = scope:KeyOf(assetData, "Preview")

                    return scope:Slot({
                        Size = UDim2.fromOffset(100, 100),
                        Data = assetData,
                        Outlined = isSelected,
                        Disabled = isPreview,

                        [OnEvent("Activated")] = function()
                            selectedAssetId:set(peek(assetId))
                        end
                    })
                end,

                Styling = {
                    scope:UIShadow({
                        BlurRadius = UDim.new(0, 32),
                        Color = Colors.WaterShadow
                    })
                }
            }),

            Preview = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,

                Content = {
                    Obtainment = scope:Computed(function(use, scope: typeof(scope))
                        if not use(isPreview) then
                            return
                        end

                        return scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),
                            Theme = "DarkWater",
                            BackgroundTransparency = 0.25,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Locked,
                                    ImageGradient = Colors.Gradients.SummerWhite
                                }),
                                scope:SplitTextLabel({
                                    Text = scope:TKeyOf(assetStates.Info, { "Obtainment" }, ""),
                                    TextSize = 20,
                                    TextGradient = Colors.Gradients.SummerWhite,
                                    StrokeColor = Colors.WaterShadow,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    LayoutOrder = 10
                                })
                            }
                        })
                    end)
                },
                Styling = {
                    scope:RawModelViewportModel({
                        Size = UDim2.new(1, 32, 1, 32),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Distance = 4.5,
                        Model = scope:FishingCharacter({
                            FishingRod = assetStates.Asset
                        }),
                        CameraOffset = CFrame.fromOrientation(0, -math.pi / 4, 0) * CFrame.new(1, 0, 0),
                        FillColor = primaryColor,
                        FillTransparency = intro,
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,

                        [Keys.Parallax] = true
                    })
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),

            SelectionInfo = scope:FishingAssetWindow({
                Size = UDim2.new(0, 480, 1, 0),
                AssetStates = assetStates,
                Gradient = gradient,
                LayoutOrder = 10
            })
        }
    }))
end
