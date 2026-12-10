local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    Billboards = require(Package.Components.Base.Billboards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SparkleDecal = require(Package.Components.Decals.Sparkle)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local attachment = scope:New "Attachment" {
                CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -4),
                Parent = workspace.Terrain
            }

            local billboardState = scope:Billboards()
            local isVisible = scope:Value()

            billboardState[attachment] = {
                Visible = isVisible,
                Gui = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isVisible) then
                        return
                    end

                    local count = 100
                    local formattedCount = Utils.formatNumber(count)
                    local gradient = Colors.Gradients.Yen

                    return scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        AnchorPoint = Vector2.new(0.5, 1),
                        BackgroundTransparency = 0.5,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        Padding = UDim.new(0, 0),
                        Parent = target,

                        [Children] = {
                            scope:New "UIScale" {},

                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Crown,
                                ImageGradient = gradient
                            }),
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = formattedCount,
                                TextSize = 32,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                LayoutOrder = 10,

                                [Children] = scope:Sizeless({
                                    [Children] = {
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(0, 0.5),
                                            AnchorPoint = Vector2.new(1, 0.5),

                                            [Children] = scope:New "UIGradient" {
                                                Color = gradient,
                                                Rotation = 90
                                            }
                                        }),
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(1, 0.5),
                                            AnchorPoint = Vector2.new(0, 0.5),
                                            MirrorXAxis = true,

                                            [Children] = scope:New "UIGradient" {
                                                Color = gradient,
                                                Rotation = 90
                                            }
                                        })
                                    }
                                })
                            }),
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Rerolls Spent",
                                TextGradient = Colors.Gradients.Yen,
                                GradientRotation = 90,
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 20
                            })
                        }
                    })
                end)
            }
        end)
    )

    return function()
        scope:doCleanup()
    end
end
