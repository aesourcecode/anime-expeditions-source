local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Button = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    Visible: Fusion.UsedAs<boolean>?,
    UIScale: Fusion.UsedAs<number>?,
    OnSkip: () -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Styling
    local deviceScale = scope:DeviceScale()
    local uiScale = props.UIScale
        or scope:Computed(function(use)
            return math.clamp(use(deviceScale), 0.85, 1.15)
        end)

    -- Callbacks
    local function skipCutscene()
        if peek(props.Visible) == false then
            return
        end

        props.OnSkip()
    end

    return scope:Button({
        Name = "SkipCutsceneButton",
        Size = UDim2.fromOffset(208, 52),
        Position = UDim2.new(1, -24, 1, -24),
        AnchorPoint = Vector2.one,
        Visible = props.Visible,
        Interactable = props.Visible,

        [OnEvent("Activated")] = skipCutscene,

        Content = scope:New "Frame" {
            Name = "Background",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.45,
            BorderSizePixel = 0,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = Constants.CornerRadius.PrimaryButton
                },
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 1),
                    Text = "Skip Cutscene",
                    TextSize = 22,
                    StrokeThickness = 2,
                    RichText = false
                })
            }
        },

        [Children] = scope:New "UIScale" {
            Scale = uiScale
        }
    })
end
