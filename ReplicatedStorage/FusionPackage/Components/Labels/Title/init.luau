local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local FillDirectory = script:WaitForChild("Fill")
local BadgeDirectory = script:WaitForChild("Badge")
local DecalDirectory = script:WaitForChild("Decal")
local TextDirectory = script:WaitForChild("Text")

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}

type Properties = StyledBlock.Properties & TitleProcessor.Properties & {
    TitleStates: TitleProcessor.State?,
    Detailed: Fusion.UsedAs<boolean>?,
    FullLength: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 44),
    AutomaticSize = Enum.AutomaticSize.X,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(0, 4),
    Detailed = true,
    FullLength = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)
    local _hasTitle = scope:IsValid(titleStates.Asset)
    local hasTitleBadge = scope:IsValid(titleStates.Badge)
    local hasTitleDecal = scope:IsValid(titleStates.Decal)

    local textComponent = scope:Fallback(scope:ChildOf(TextDirectory, titleStates.TextType), TextDirectory.Default)
    local fillComponent = scope:Fallback(scope:ChildOf(FillDirectory, titleStates.FillType), FillDirectory.Default)
    local badgeComponent = scope:Fallback(scope:ChildOf(BadgeDirectory, titleStates.Asset), BadgeDirectory.Default)
    local decalComponent = scope:Fallback(scope:ChildOf(DecalDirectory, titleStates.Asset), DecalDirectory.Default)

    return scope:StyledBlock(Utils.merge(
        props,
        {
            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = scope:Switch(hasTitleBadge)({
                        [true] = UDim.new(0, 32),
                        [false] = UDim.new(0, 12)
                    }),
                    PaddingRight = scope:Switch(hasTitleDecal)({
                        [true] = UDim.new(0, 16),
                        [false] = UDim.new(0, 12)
                    })
                },
                Text = scope:Construct(
                    textComponent,
                    Utils.merge(props, {
                        Size = UDim2.fromOffset(0, 24),
                        AutomaticSize = Enum.AutomaticSize.X,
                        TextSize = 24,
                        TitleStates = titleStates,

                        [Children] = {}
                    })
                )
            },
            Styling = {
                Fill = scope:Construct(fillComponent, Utils.merge(props, { TitleStates = titleStates }))
            },
            Overlay = {
                Badge = scope:Construct(
                    badgeComponent,
                    Utils.merge(props, {
                        Size = UDim2.fromOffset(64, 64),
                        Position = UDim2.fromScale(0, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        TitleStates = titleStates
                    })
                ),
                Decal = scope:Construct(
                    decalComponent,
                    Utils.merge(props, {
                        Size = UDim2.fromOffset(64, 64),
                        Position = UDim2.fromScale(1, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        TitleStates = titleStates
                    })
                )
            },
            [Children] = {
                props[Children],

                scope:New "UIPadding" {
                    PaddingLeft = scope:Switch(hasTitleBadge)({
                        [true] = UDim.new(0, 18),
                        [false] = UDim.new(0, 0)
                    }),
                    PaddingRight = scope:Switch(hasTitleDecal)({
                        [true] = UDim.new(0, 18),
                        [false] = UDim.new(0, 0)
                    }),
                    PaddingTop = UDim.new(0, 4),
                    PaddingBottom = UDim.new(0, 4)
                }
            }
        } :: Properties
    ))
end
