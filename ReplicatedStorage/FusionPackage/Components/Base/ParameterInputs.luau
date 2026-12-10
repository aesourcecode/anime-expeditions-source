local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray)
}
local SettingInputDirectory = Package.Components.Menu.Settings.Setting
local SandboxInputDirectory = Package.Components.Game.SandboxControls

type Properties = DarkGrayScrollingFrame.Properties & {
    Parameters: Fusion.UsedAs<{
        [number]: {
            Parameter: string,
            Value: any?,
            InputType: string,
            DisplayName: string?,
            Gradient: ColorSequence?,
            OnChanged: ((parameter: string, newValue: any) -> ())?,
            [any]: any
        }
    }>,
    Output: Fusion.Value<{ [string]: any }>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ItemsPerRow: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,
    LabelProps: { [any]: any }?,
    FitLabelHeight: boolean?,
    RowGap: Fusion.UsedAs<UDim>?,
    RowVerticalPadding: Fusion.UsedAs<UDim>?,
    ContainerConstructor: typeof(Components.DarkGrayScrollingFrame)?,
    OnParameterChanged: (parameter: string, newValue: any) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    Wraps = true,
    BackgroundTransparency = 0.25,
    StyledBlockConstructor = Components.BlackBlock,
    ItemsPerRow = 1,
    ContainerConstructor = Components.DarkGrayScrollingFrame,
    Gradient = Colors.Gradients.BrightBlue,
    Padding = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local parameters = props.Parameters
    local parameterValues = props.Output or scope:Value({})

    -- Styling
    local gradient = props.Gradient

    return props.ContainerConstructor(
        scope,
        Utils.merge(props, {
            Gradient = Colors.Gradients.SolidWhite,

            Content = {
                props.Content,

                scope:ForPairs(scope:StableKeys(parameters), function(use, scope: typeof(scope), index: string)
                    local parameterInfo = scope:KeyOf(parameters, index)
                    local parameter = scope:KeyOf(parameterInfo, "Parameter")
                    local inputType = scope:KeyOf(parameterInfo, "InputType")

                    local isHidden = scope:Computed(function()
                        local inputType = use(inputType)
                        if inputType == "MultiSelection" then
                            local parameterInfo = use(parameterInfo) or {}
                            local values = use(parameterInfo.Values) or {}
                            return #values <= 0
                        end
                        return false
                    end)

                    return index,
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(isHidden) then
                                return
                            end

                            local value = scope:Fallback(
                                scope:KeyOf(parameterInfo, "Value"),
                                scope:KeyOf(parameterValues, parameter),
                                scope:KeyOf(parameterInfo, "Default"),
                                "None"
                            )

                            local fontFace = scope:TKeyOf(
                                parameterInfo,
                                { "FontFace" },
                                props.FontFace or Font.fromName("FredokaOne")
                            )
                            local displayName = scope:TKeyOf(parameterInfo, { "DisplayName" }, parameter)
                            local parameterGradient = scope:TKeyOf(parameterInfo, { "Gradient" }, gradient)
                            local onChanged = scope:TKeyOf(parameterInfo, { "OnChanged" }, props.OnParameterChanged)

                            local inputModule = scope:Fallback(
                                scope:ChildOf(SettingInputDirectory, inputType),
                                scope:ChildOf(SandboxInputDirectory, inputType)
                            )

                            local labelObject = scope:Value()
                            local labelProps = Utils.merge({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = displayName,
                                FontFace = fontFace,
                                TextSize = 22,
                                TextTransparency = 0.15,
                                TextXAlignment = Enum.TextXAlignment.Left
                            }, props.LabelProps or {})
                            if props.FitLabelHeight then
                                -- AutomaticSize can retain extra wrapped lines inside a
                                -- scaled menu.
                                local textBounds = scope:PropertyOf(labelObject, "TextBounds")
                                local scaleSize = scope:Value(Vector2.new(100, 100))
                                labelProps[Children] = {
                                    labelProps[Children],
                                    scope:New "Frame" {
                                        Name = "TextScaleProbe",
                                        Size = UDim2.fromOffset(100, 100),
                                        BackgroundTransparency = 1,
                                        Interactable = false,
                                        [Fusion.Out("AbsoluteSize")] = scaleSize
                                    }
                                }
                                labelProps.AutomaticSize = Enum.AutomaticSize.None
                                labelProps.Size = scope:Computed(function(use)
                                    local bounds = use(textBounds)
                                    local scale = math.max(use(scaleSize).Y / 100, 0.001)
                                    local height = if bounds and bounds.Y > 0 then math.ceil(bounds.Y / scale) else 22
                                    return UDim2.new(1, 0, 0, height)
                                end)
                            end

                            return scope:DarkGrayBlock({
                                Size = scope:Computed(function(use)
                                    local itemsPerRow = use(props.ItemsPerRow) or 1
                                    local padding = use(props.Padding) or UDim.new()
                                    local xInset = if itemsPerRow > 1
                                        then -padding.Offset * (itemsPerRow - 1) / itemsPerRow
                                        else 0
                                    return UDim2.new(1 / itemsPerRow, xInset, 0, 0)
                                end),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Vertical,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = scope:TKeyOf(parameterInfo, { "RowGap" }, props.RowGap or UDim.new(0, 8)),
                                LayoutOrder = index,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = props.RowVerticalPadding or UDim.new(0, 12),
                                        PaddingBottom = props.RowVerticalPadding or UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    labelObject:set(scope:StyledTextLabel(labelProps)),
                                    scope:Construct(
                                        inputModule,
                                        scope:Merge(parameterInfo, {
                                            Size = UDim2.new(1, 0, 0, 48),
                                            Value = value,
                                            FontFace = fontFace,
                                            TextSize = 22,
                                            Gradient = parameterGradient,
                                            FlexMode = Enum.UIFlexMode.Fill,
                                            OnChange = function(...)
                                                local onChanged = peek(onChanged)
                                                onChanged(peek(parameter), ...)
                                            end
                                        })
                                    )
                                }
                            })
                        end)
                end)
            }
        })
    )
end
