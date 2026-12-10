local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke)
}
local SettingInputDirectory = Package.Components.Menu.Settings.Setting
local SandboxInputDirectory = Package.Components.Game.SandboxControls

type Properties = DarkGrayBlock.Properties & {
    Info: Fusion.UsedAs<{
        Parameter: string,
        InputType: string,
        [string]: any
    }>,
    Value: Fusion.UsedAs<any>,
    UnitStates: UnitProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    OnChange: (newValue: any) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1 / 3, -16 / 3 - 1, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Vertical,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local parameter = scope:KeyOf(props.Info, "Parameter")
    local inputType = scope:KeyOf(props.Info, "InputType")
    local inputModule =
        scope:Fallback(scope:ChildOf(SettingInputDirectory, inputType), scope:ChildOf(SandboxInputDirectory, inputType))

    local gradient = props.Gradient
    local inputProps = scope:Merge(props.Info, {
        Size = UDim2.new(1, 0, 0, 48),
        Value = props.Value,
        UnitStates = props.UnitStates,
        Gradient = gradient,
        FlexMode = Enum.UIFlexMode.Fill,
        TextSize = 22,
        OnChange = props.OnChange
    })

    return scope:DarkGrayBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 18),
                PaddingRight = UDim.new(0, 18)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:TKeyOf(props.Info, { "DisplayName" }, parameter),
                TextSize = 22,
                TextTransparency = 0.15,
                TextXAlignment = Enum.TextXAlignment.Left
            }),
            scope:Computed(function(use, scope: typeof(scope))
                local inputModule = use(inputModule)
                if not inputModule then
                    return
                end

                local success, result = pcall(require, inputModule)
                if not success then
                    warn(result)
                    return
                end

                local constructor = result
                local inputProps = use(inputProps)
                local success, result = pcall(constructor, scope, inputProps)

                if success then
                    return result
                else
                    warn(result)
                end
            end)
        }
    }))
end
