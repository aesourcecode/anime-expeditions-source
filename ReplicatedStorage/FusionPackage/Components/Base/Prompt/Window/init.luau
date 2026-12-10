local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    Prompt = require(Package.Components.Base.Prompt),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Background = require(Package.Components.Prompts.Styling.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Checkered = require(Package.Components.Patterns.Checkered)
}

export type Properties = Prompt.Properties & {
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Padding: Fusion.UsedAs<UDim>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    CornerRadius: Fusion.UsedAs<UDim>?,

    DirectChildren: Fusion.Child?,
    ContentConstructor: ((scope: Fusion.Scope) -> Fusion.Child)?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(640, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    ClearOnInput = true
}

return function(parentScope: Fusion.Scope, props: Properties)
    local props = Utils.merge(DefaultProperties, props)

    return Prompt(
        parentScope,
        Utils.merge(props, {
            Constructor = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)
                local intro = scope:Intro(12)

                return scope:StyledBlock(Utils.merge(props, {
                    Name = "PromptWindow",
                    Position = scope:Lerp(UDim2.fromScale(0.5, 0.6), UDim2.fromScale(0.5, 0.5), intro),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Active = true,
                    ZIndex = 10,

                    Content = {
                        props[Children],

                        scope:Computed(function(use, scope: typeof(scope))
                            local constructor = use(props.ContentConstructor)
                            if constructor then
                                local success, result = pcall(constructor, scope)
                                if not success then
                                    warn(result)
                                    return
                                end
                                return result
                            end
                        end)
                    },
                    Styling = {
                        scope:Background({
                            StrokeThickness = 3,
                            CornerRadius = props.CornerRadius or Constants.CornerRadius.Prompt
                            -- Gradient = props.Gradient,
                        }),
                        scope:New "TextButton" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Selectable = false,
                            ZIndex = -10
                        }
                    },

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        },
                        CloseButton = scope:Computed(function(use, scope: typeof(scope))
                            if not use(props.HideCloseButton) then
                                return scope:Sizeless({
                                    ZIndex = 100,

                                    [Children] = scope:CloseButton({
                                        Position = UDim2.new(1, 8, 0, -8),
                                        AnchorPoint = Vector2.xAxis,

                                        [OnEvent("Activated")] = function()
                                            parentScope:doCleanup()
                                        end
                                    })
                                })
                            end
                        end)
                    }
                }))
            end
        })
    )
end
