local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine)
}

export type Properties = {
    Text: Fusion.UsedAs<string>?,
    GuiObjects: Fusion.UsedAs<{ GuiObject }>,
    -- False leaves only the pulsing glow.
    Shine: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    GuiObjects = {}
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    -- Tutorial highlights are the glow and shine only.
    local tutorialStatus = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Status")

    scope
        :Observer(scope:ForValues(props.GuiObjects, function(use, scope: typeof(scope), guiObject: GuiObject)
            local isInteractable = scope:PropertyOf(guiObject, "Interactable")

            scope
                :Observer(scope:Computed(function(use, scope: typeof(scope))
                    if not use(isInteractable) then
                        return
                    end

                    -- States
                    local _guiInset = scope:GuiInset()
                    local _absoluteSize = scope:PropertyOf(guiObject, "AbsoluteSize")
                    local _absolutePosition = scope:PropertyOf(guiObject, "AbsolutePosition")

                    local uiCorner = scope:DescendantOf(guiObject, "#Styling >> UICorner")
                    local cornerRadius = scope:Fallback(scope:PropertyOf(uiCorner, "CornerRadius"), UDim.new())
                    local parent = scope:Fallback(scope:DescendantOf(guiObject, "#Overlay"), guiObject)

                    -- Styling
                    local _intro = scope:Intro(25)
                    local osClock = scope:OsClock(false)
                    local hasText = scope:IsValid(props.Text)

                    local transparency = scope:Computed(function(use)
                        local osClock = use(osClock)
                        local alpha = math.sin(osClock * 8)
                        return math.lerp(0.75, 0, (alpha + 1) / 2)
                    end)

                    return {
                        Glow = scope:New "UIShadow" {
                            Color = Colors.White,
                            Transparency = transparency,
                            BlurRadius = UDim.new(0, 24),
                            Spread = UDim2.fromOffset(8, 8),
                            ZIndex = -1000,
                            Parent = guiObject
                        },
                        scope:New "Folder" {
                            Parent = parent,

                            [Children] = {
                                scope:Frame({
                                    Size = UDim2.fromScale(1, 1),
                                    Position = UDim2.fromScale(1, 1),
                                    AnchorPoint = Vector2.one,
                                    ZIndex = 10,

                                    [Children] = {
                                        Label = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(hasText) then
                                                return
                                            end

                                            return scope:StyledIconLabel({
                                                Position = UDim2.new(0.5, 0, 0, -8),
                                                AnchorPoint = Vector2.new(0.5, 1),
                                                Text = props.Text,
                                                TextGradient = Colors.Gradients.BrightGreen,
                                                Icon = Images.Icons_26px.DownArrow,
                                                IconGradient = Colors.Gradients.BrightGreen,
                                                Theme = "FutureGray",
                                                StyledBlockConstructor = Components.ThemedBlock
                                            })
                                        end),
                                        GradientShine = if props.Shine == false
                                            then nil
                                            else scope:Frame({
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundTransparency = 0,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = cornerRadius
                                                    },
                                                    scope:GradientShine({
                                                        Speed = 0.5,
                                                        Interval = 0.5,
                                                        Rotation = 45
                                                    })
                                                }
                                            }),
                                        Outline = scope:Computed(function(use, scope: typeof(scope))
                                            if use(tutorialStatus) == "Active" then
                                                return
                                            end

                                            return scope:Stroke({
                                                Inset = -3,
                                                Thickness = 2,
                                                Color = Colors.White,
                                                Transparency = transparency,
                                                CornerRadius = cornerRadius,
                                                ZIndex = -10
                                            })
                                        end)
                                    }
                                })
                            }
                        }
                    }
                end))
                :onChange(function() end)
        end))
        :onChange(function() end)
end
