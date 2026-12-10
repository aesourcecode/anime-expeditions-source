local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    ImageCarousel = require(Package.Components.Base.Image.ButtonCarousel),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Title = "Building Preview",
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates
    local previewImages = scope:KeyOf(buildingStates.Info, "PreviewImages")
    local hasPreviewImages = scope:IsValid(previewImages)

    -- Styling
    local gradient = props.Gradient

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasPreviewImages) then
            return scope:Block(Utils.merge(props, {
                [Children] = {
                    props[Children],

                    Title = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = props.Title,
                        TextSize = 20,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:GrayStrokeBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:ImageCarousel({
                                Size = UDim2.fromScale(1, 1),
                                Images = previewImages,
                                Gradient = gradient,
                                CornerRadius = UDim.new(0, 8)
                            })
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }))
        end

        return scope:New "Frame" {
            BackgroundTransparency = 1,
            LayoutOrder = props.LayoutOrder,

            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }
    end)
end
