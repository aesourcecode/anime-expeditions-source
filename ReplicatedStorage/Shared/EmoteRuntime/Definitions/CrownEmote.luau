-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Use PlaySequence for intro/idle tracks and
-- context:Billboard(gui, part, offset) for attached UI. Keep player/workspace access in
-- the context. Copy Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Emote: Types.Definition = {
    Information = { MovementCancel = true, IgnoreFollowers = true },
    Play = function(context: Types.Context)
        local FusionPackage = ReplicatedStorage.FusionPackage
        local Fusion = require("@packages/Fusion")
        local Colors = require(FusionPackage.Colors)
        local Images = require(FusionPackage.Images)
        local State = require(FusionPackage.State)
        local FusionUtils = require(FusionPackage.Utils)
        local Children = Fusion.Children
        local scoped = Fusion.scoped

        local Components = {
            Block = require(FusionPackage.Components.Base.Block),
            Sizeless = require(FusionPackage.Components.Base.Sizeless),
            StyledTextLabel = require(FusionPackage.Components.Base.StyledTextLabel),
            GlowTextLabel = require(FusionPackage.Components.Base.StyledTextLabel.Glow),
            Icon_26px = require(FusionPackage.Components.Icons.Icon_26px),
            SparkleDecal = require(FusionPackage.Components.Decals.Sparkle)
        }

        local ownerStats = context.ExtraData.OwnerStats
        local traitsRolled = if ownerStats then ownerStats.TraitsRerolled or 0 else 0
        if context.IsLocal then
            local intro =
                context:PlayAnimation(context.Character, context:Animation("Animations/Start"), { LoadOnly = true })
            local idle = context:PlayAnimation(context.Character, context:Animation("Animations/Loop"), {
                Looped = true,
                LoadOnly = true
            })
            context:PlaySequence({ { intro }, { idle } })
        end
        local adornee = context.Character:FindFirstChild("Left Arm")
        if not adornee or not adornee:IsA("BasePart") then
            return
        end
        local scope = scoped(Fusion, State, Components)
        context:Add(function()
            scope:doCleanup()
        end)
        local part = Instance.new("Part")
        part.Transparency = 1
        part.Size = Vector3.one * context.Character:GetScale()
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Massless = true
        context:Weld(adornee, part, CFrame.new(0, -1, 0))
        part.Parent = adornee
        context:Add(part)
        local formattedCount = FusionUtils.formatNumber(traitsRolled)
        local gradient = Colors.Gradients.Yen

        local gui = scope:Block({
            AutomaticSize = Enum.AutomaticSize.XY,
            AnchorPoint = Vector2.new(0.5, 1),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            Name = "EmoteBillboard",
            ZIndex = 10,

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
        context:Billboard(gui, part, Vector3.new(0, context.Character:GetScale(), 0))
    end
}
return Emote
