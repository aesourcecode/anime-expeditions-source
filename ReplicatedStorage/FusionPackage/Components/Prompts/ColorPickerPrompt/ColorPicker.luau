local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ColorEditorProcessor = require(Package.Components.Processors.Colors.ColorEditor)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Button = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    SaturationValuePicker = require(Package.Components.Prompts.ColorPickerPrompt.SaturationValuePicker),
    HuePicker = require(Package.Components.Prompts.ColorPickerPrompt.HuePicker)
}

type Properties = {
    ColorStates: ColorEditorProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local colorStates = props.ColorStates
    local props = Utils.merge(DefaultProperties, props)

    return scope:Block({
        Size = props.Size,
        AutomaticSize = Enum.AutomaticSize.None,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Padding = UDim.new(0, 12),

        [Children] = {
            Pickers = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:SaturationValuePicker({
                        Size = UDim2.fromScale(0, 1),
                        ColorStates = colorStates,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:HuePicker({
                        ColorStates = colorStates,
                        LayoutOrder = 10
                    })
                }
            }),

            TextBoxes = scope:Block({
                Size = UDim2.new(1, 0, 0, 48),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),

                [Children] = {
                    RGB = scope:ForPairs(
                        { "R", "G", "B" },
                        function(use, scope: typeof(scope), index: number, key: string)
                            local state = colorStates[key]
                            local text = scope:Value()

                            local function resetText()
                                local value = peek(state)
                                text:set(math.round(value * 255))
                            end
                            scope:Observer(state):onBind(resetText)

                            local function onFocusLost(newText: string)
                                local newValue = tonumber(newText)
                                if newValue then
                                    local clampedValue = math.clamp(newValue, 0, 255)
                                    local input = {}

                                    for index, inputKey in { "R", "G", "B" } do
                                        if inputKey ~= key then
                                            input[index] = peek(colorStates[inputKey]) * 255
                                        else
                                            input[index] = clampedValue
                                        end
                                    end

                                    local success, result = pcall(Color3.fromRGB, table.unpack(input))
                                    if success and result then
                                        local h, s, v = result:ToHSV()

                                        colorStates.Hue:set(h)
                                        colorStates.Saturation:set(s)
                                        colorStates.Value:set(v)
                                    end
                                end
                                resetText()
                            end

                            return index,
                                scope:TextBox({
                                    Size = UDim2.fromScale(0, 1),
                                    PlaceholderText = "0-255",
                                    Text = text,
                                    TextSize = 22,
                                    Tag = key,
                                    LayoutOrder = index,
                                    OnFocusLost = onFocusLost,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Custom,
                                        GrowRatio = 0.75
                                    }
                                })
                        end
                    ),
                    Hex = scope:Computed(function(use, scope: typeof(scope))
                        local state = colorStates.Hex
                        local text = scope:Value()

                        local function resetText()
                            local value = peek(state)
                            text:set(value)
                        end
                        scope:Observer(state):onBind(resetText)

                        local function onFocusLost(newText: string)
                            local success, result = pcall(Color3.fromHex, newText)
                            if not success or not result then
                                resetText()
                                return
                            end

                            local h, s, v = result:ToHSV()
                            colorStates.Hue:set(h)
                            colorStates.Saturation:set(s)
                            colorStates.Value:set(v)
                        end

                        return scope:TextBox({
                            Size = UDim2.fromScale(0, 1),
                            PlaceholderText = "Hex",
                            Text = text,
                            TextSize = 22,
                            Tag = "#",
                            HorizontalPadding = UDim.new(0, 8),
                            LayoutOrder = 10,
                            OnFocusLost = onFocusLost,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Custom,
                                GrowRatio = 1
                            }
                        })
                    end)
                }
            })
        }
    })
end
