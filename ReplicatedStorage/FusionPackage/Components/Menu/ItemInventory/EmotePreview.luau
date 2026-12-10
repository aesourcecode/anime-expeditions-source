local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    EquipButton = require(Package.Components.Base.AssetPreview.EquipButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    EmoteWheelPrompt = require(Package.Components.Prompts.EmoteWheel)
}

export type Properties = StyledBlock.Properties & {
    ID: Fusion.UsedAs<string>?,
    EquippingUnitID: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideActions: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local emoteStates = scope:EmoteProcessor(props)
    local hasDescription = scope:IsValid(emoteStates.Description)
    local playerModel = scope:PlayerModel(Players.LocalPlayer.UserId)
    local hasType = scope:IsValid(emoteStates.SubType)

    -- Styling
    local intro = scope:Intro(8)
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local _osClock = scope:OsClock(1 / 25)

    local gradient = scope:Switch(emoteStates.HasAsset)({
        [false] = props.Gradient,
        [true] = emoteStates.Gradient
    })

    scope:Observer(emoteStates.Asset):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function viewWheel()
        scope:EmoteWheelPrompt({
            Editing = true,
            OnSelect = function(slotIndex: number)
                Actions.UnequipEmoteFromSlotIndex(slotIndex)
            end
        })
    end
    local function onEquip()
        scope:EmoteWheelPrompt({
            Equipping = true,
            OnSelect = function(slotIndex: number)
                Actions.EquipEmote(peek(emoteStates.Asset), slotIndex)
            end
        })
    end
    local function onUnequip()
        Actions.UnequipEmoteFromSlotIndex(peek(emoteStates.EquippedIndex))
    end

    return component:set(scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PreviewWindow({
                SubHeaderText = scope:Switch(emoteStates.HasAsset)({
                    [true] = scope:Switch(hasType)({
                        [false] = scope:Output(string.format, "%s Emote", emoteStates.Rarity),
                        [true] = scope:Output(string.format, "%s %s Emote", emoteStates.Rarity, emoteStates.SubType)
                    })
                }),
                HeaderText = emoteStates.Name,
                Gradient = gradient,
                ZIndex = -10,

                Styling = {
                    props.Styling,

                    Model = scope:ModelDisplay({
                        Size = UDim2.fromScale(1.5, 1),
                        Position = UDim2.fromScale(0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0),
                        Model = playerModel,
                        Animation = emoteStates.Animation,
                        CameraDistance = 10,
                        CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return inputPosition.X * -0.75
                        end),
                        CameraOffset = scope:Lerp(Vector3.new(0, 0.5, 0), Vector3.new(0, 0.25, 0), intro),
                        ImageTransparency = scope:Lerp(1, props.ImageTransparency or 0, intro),
                        ShadowTransparency = scope:Lerp(1, 0, intro),
                        Visible = emoteStates.HasAsset,
                        ZIndex = 90
                    })
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Description = scope:Computed(function(use, scope: typeof(scope))
                if use(hasDescription) then
                    return scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 25,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = emoteStates.Description,
                                TextSize = 18,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true
                            })
                        },
                        Styling = {
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius - UDim.new(0, 2)
                            })
                        }
                    })
                end
            end),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(emoteStates.Equipped) then
                    return scope:DarkGrayLabel({
                        Label = "Equipped",
                        Text = scope:Output(string.format, "Slot %s", emoteStates.EquippedIndex),
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4),
                        LayoutOrder = 90,

                        Content = scope:Icon_26px({
                            Icon = Images.Icons_26px.Check,
                            LayoutOrder = 100,

                            [Children] = scope:New "UIGradient" {
                                Color = Colors.Gradients.Green,
                                Rotation = 90
                            }
                        })
                    })
                end
            end),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideActions) then
                    return scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 100,

                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 30,

                            [Children] = {
                                Equip = scope:EquipButton({
                                    Size = UDim2.fromOffset(0, 56),
                                    AssetStates = emoteStates,
                                    Gradient = gradient,
                                    LayoutOrder = 10,

                                    OnEquip = onEquip,
                                    OnUnequip = onUnequip,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        }),
                        Styling = scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0,
                            BackgroundColor3 = Colors.Black,
                            CornerRadius = Constants.CornerRadius.Menu,
                            CornerPosition = Vector2.new(1, 1)
                        })
                    })
                end
            end)
        }
    })))
end
