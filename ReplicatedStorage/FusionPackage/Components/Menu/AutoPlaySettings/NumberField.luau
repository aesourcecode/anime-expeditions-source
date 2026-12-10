local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = {
    Label: string,
    Value: Fusion.UsedAs<number>,
    Min: Fusion.UsedAs<number>?,
    Max: Fusion.UsedAs<number>?,
    AllowAny: boolean?,
    AnyText: string?,
    Size: Fusion.UsedAs<UDim2>?,
    LayoutOrder: number?,
    OnChanged: (number) -> boolean?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isMounted = true
    table.insert(scope, function()
        isMounted = false
    end)
    local allowAny = props.AllowAny ~= false
    local text = scope:Computed(function(use)
        local value = use(props.Value) or -1
        return if value < 0 and allowAny then "" else tostring(value)
    end)

    -- Callbacks
    local function commit(value: number): boolean
        return props.OnChanged(value) ~= false and isMounted
    end

    local function onFocusLost(input: string): string?
        if allowAny and not string.find(input, "%S") then
            if commit(-1) then
                return ""
            end
        end
        local value = tonumber(input)
        if value and math.isfinite(value) then
            local minimum = peek(props.Min) or 1
            local maximum = math.max(minimum, peek(props.Max) or 10000)
            value = math.clamp(math.floor(value), minimum, maximum)
            if commit(value) then
                return tostring(value)
            end
        end
        return if isMounted then peek(text) else nil
    end

    return scope:DarkGrayBlock({
        Size = props.Size or UDim2.new(0.5, -6, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = props.Label,
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextXAlignment = Enum.TextXAlignment.Left
            }),
            scope:Block({
                Size = UDim2.new(1, 0, 0, 48),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    scope:TextBox({
                        Text = text,
                        PlaceholderText = props.AnyText or "No Limit",
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        OnFocusLost = onFocusLost,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    if allowAny
                        then scope:PrimaryButton({
                            Size = UDim2.fromOffset(66, 48),
                            Text = "Reset",
                            TextSize = 16,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = function()
                                commit(-1)
                            end
                        })
                        else nil
                }
            })
        }
    })
end
