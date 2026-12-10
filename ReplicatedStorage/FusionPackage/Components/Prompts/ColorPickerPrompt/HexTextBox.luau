local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Value: Fusion.Value<Color3>,
    OnChange: (newColor: Color3) -> (),
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(0, 1),
    PlaceholderText = "Hex",
    TextSize = 22,
    Tag = "#",
    HorizontalPadding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local text = scope:Value()

    local function resetText()
        local value = peek(props.Value) or Colors.White
        local hex = value:ToHex()
        text:set(hex)
    end
    scope:Observer(props.Value):onBind(resetText)

    local function onFocusLost(newText: string)
        local success, result = pcall(Color3.fromHex, newText)
        if not success or not result then
            resetText()
            return
        end

        props.OnChange(result)
    end

    return scope:TextBox(Utils.merge(props, {
        Text = text,
        OnFocusLost = onFocusLost,
        OnChange = function() end
    }))
end
