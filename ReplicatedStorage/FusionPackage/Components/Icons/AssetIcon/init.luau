local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local castToState = require("@packages/Fusion").castToState

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Frame = require(Package.Components.Base.Frame)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Shine = require(Package.Components.Effects.Shine),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip)
}

export type Properties = Frame.Properties & {
    Asset: Fusion.UsedAs<string?>,
    AssetStates: AssetDataProcessor.State?,
    Disabled: Fusion.UsedAs<boolean>?,
    Shining: Fusion.UsedAs<boolean>?,
    ShineRays: Fusion.UsedAs<boolean>?,
    ShineGradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    IntroSpring: Fusion.UsedAs<number>?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    HasTooltip: boolean?,
    HideText: boolean?,

    Text: Fusion.UsedAs<string>?,
    SubText: Fusion.UsedAs<string>?,
    Amount: Fusion.UsedAs<number>?,
    TextSize: Fusion.UsedAs<number>?,
    TextGradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,

    Inputs: Fusion.UsedAs<{
        [string]: StyledTextLabel.Properties & {
            TagText: Fusion.UsedAs<string>?
        }
    }>?,
    OnContentConstructed: ((scope: Fusion.Scope, content: GuiObject) -> ())?
}
local DefaultProperties: Properties = {
    CameraDistance = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local typeConstructor = scope:ChildOf(script, assetStates.Type) -- Asset type constructor
    local assetConstructor = scope:ChildOf(typeConstructor, assetStates.Asset) -- Asset-specific constructor

    local function subText(scope: typeof(scope))
        return scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 0.5),
            Text = props.SubText,
            TextScaled = true,
            TextGradient = props.TextGradient,
            GradientRotation = props.GradientRotation,
            TextTransparency = props.ImageTransparency,
            StrokeThickness = props.StrokeThickness,
            StrokeTransparency = props.ImageTransparency,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
        })
    end

    local function textContainer(scope: typeof(scope))
        local hasSubText = if castToState(props.SubText) then scope:IsValid(props.SubText) else nil

        return scope:Block({
            Size = UDim2.new(0.75, 0, 0.3, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.new(0.75, 0, 0.725, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            ZIndex = 10,

            [Children] = {
                SubText = if castToState(props.SubText)
                    then scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSubText) then
                            return subText(scope)
                        end
                    end)
                    elseif props.SubText ~= nil then subText(scope)
                    else nil,
                Text = scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = if type(props.Text) == "string"
                        then props.Text
                        else scope:Computed(function(use, scope: typeof(scope))
                            local text = use(props.Text)
                            if type(text) == "string" then
                                return text
                            end

                            local amount = use(assetStates.Amount)
                            if amount == nil then
                                amount = use(props.Amount)
                            end
                            local amountType = type(amount)
                            if (amountType == "number" or amountType == "string") and amount > 1 then
                                return `{Utils.formatNumber(amount)}x`
                            end
                            return ""
                        end),
                    TextScaled = if castToState(props.TextSize)
                        then scope:IsInvalid(props.TextSize)
                        else props.TextSize == nil,
                    TextSize = props.TextSize,
                    TextTransparency = props.ImageTransparency,
                    StrokeThickness = props.StrokeThickness,
                    StrokeTransparency = props.ImageTransparency,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    FontFace = props.FontFace,
                    LayoutOrder = 10
                })
            }
        })
    end

    return scope:Frame(Utils.merge(props, {
        [Keys.Tooltip] = props[Keys.Tooltip] or (props.HasTooltip and scope:Computed(function(
            use,
            scope: typeof(scope)
        )
            return scope:AssetTooltip({ AssetStates = assetStates, Inputs = props.Inputs })
        end)),

        [Children] = {
            props[Children],

            Icon = scope:Computed(function(use, scope: typeof(scope))
                local iconConstructor = use(assetConstructor)
                    or use(typeConstructor)
                    or script:FindFirstChild("Default")
                if not iconConstructor then
                    return
                end

                local success, result = pcall(require, iconConstructor)
                if not success then
                    warn(result)
                    return
                end

                local constructor = result
                local success, result = pcall(
                    constructor,
                    scope,
                    Utils.merge(props, {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.new(),
                        AnchorPoint = Vector2.zero,
                        Asset = assetStates.Asset,
                        Data = assetStates.Data,
                        AssetStates = assetStates,
                        IntroSpring = props.IntroSpring or scope:Intro(12),
                        ZIndex = 0,
                        [Children] = {}
                    })
                )
                if not success then
                    warn(result)
                    return
                end

                local content = result
                if props.OnContentConstructed then
                    local success, result = pcall(props.OnContentConstructed, scope, content)
                    if not success then
                        warn(result)
                    end
                end
                return content
            end),

            TextContainer = if not props.HideText then textContainer(scope) else nil,

            ShineRays = if props.ShineRays
                then scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.ShineRays) then
                        return
                    end

                    return scope:Shine({
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = scope:Fallback(props.ShineGradient, assetStates.Gradient),
                        ZIndex = -10000
                    })
                end)
                else nil
        }
    }))
end
