local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    DarkTag = require(Package.Components.Labels.DarkTag),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Wind = require(Package.Components.Decals.Wind),
    CompassCenter = require(Package.Components.Decals.CompassCenter),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DialogueProcessor = require(Package.Components.Processors.Dialogue),
    InstructionIcon = require(script.InstructionIcon),
    DialogueHeader = require(script.Header),
    ExpeditionHireProcessor = require(Package.Components.Processors.ExpeditionHire),
    UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit)
}

export type Properties = {
    Dialogue: Fusion.UsedAs<Types.DialogueBlock>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnClose: (() -> ())?,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 12)
}

return function(parentScope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(parentScope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        HideUI = true,
        SinkInput = false,
        UniqueID = "Dialogue",
        StackOrder = -1,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            local button = scope:Value()
            local shineParent = scope:Value()
            local buttonStates = scope:ButtonStates(button, nil, 1)
            local dialogueStates = scope:DialogueProcessor(props.Dialogue)

            -- Expedition Hire Preview
            local hireStates = scope:ExpeditionHireProcessor({
                Choices = dialogueStates.Choices
            })

            local isVisible = scope:Value(true)
            local introSpeed = scope:Value(10)
            local intro = scope:Intro(introSpeed, nil, nil, isVisible)

            local transparency = scope:Lerp(1, 0, intro)
            local gradient = scope:Fallback(props.Gradient, dialogueStates.Gradient, Colors.Gradients.BrightBlue)
            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = gradient,
                StepTime = 1 / 25,
                Keypoints = 3
            })

            local function shine(rotation: number)
                scope:ShineSwipe({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0.75,
                    Gradient = Colors.Gradients.DarkGrey,
                    Lifetime = 1.5,
                    Rotation = rotation,
                    CornerRadius = Parameters.CornerRadius,
                    ZIndex = 25,
                    Parent = shineParent
                })
            end
            local function close()
                if not peek(isVisible) then
                    return
                end

                introSpeed:set(45)
                isVisible:set(false)

                table.insert(
                    scope,
                    task.delay(0.1, function()
                        promptScope:doCleanup()
                    end)
                )
            end

            scope:Observer(dialogueStates.DialogueCompleted):onChange(close)
            scope:Observer(Shared.ActiveMenu):onChange(close)
            scope:BindAction("DialogueClose", close)

            -- Track all active dialogue prompts
            local activeDialogue = scope:GetState("ActiveDialogue", {})
            local dialoguePrompts = peek(activeDialogue)
            dialoguePrompts[scope] = true
            activeDialogue:set(dialoguePrompts)

            table.insert(scope, function()
                dialoguePrompts[scope] = nil
                activeDialogue:set(dialoguePrompts)
            end)

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 1),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:New "UIPadding" {
                        PaddingBottom = scope:Lerp(UDim.new(0, 120), UDim.new(0, 120), intro)
                    },
                    DialogueWindow = button:set(scope:ButtonBase({
                        Size = UDim2.fromOffset(720, 180),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = props.Position or UDim2.fromScale(0.5, 1),
                        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 1),
                        DisableScaling = true,
                        Interactable = scope:Computed(function(use, scope: typeof(scope))
                            return not use(dialogueStates.HasChoices)
                                and (not use(dialogueStates.TextCompleted) or use(dialogueStates.AwaitingContinue))
                        end),

                        [OnEvent("Activated")] = function()
                            shine(90)

                            if not peek(dialogueStates.TextCompleted) then
                                Actions.DialogueSkipText()
                            else
                                Actions.DialogueContinue()
                            end
                        end,

                        Content = {
                            scope:StyledBlock({
                                Size = UDim2.new(1, 0, 0, 180),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 16),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 32),
                                        PaddingBottom = UDim.new(0, 48),
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = UDim.new(0, 32)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = dialogueStates.Text,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        TextSize = 22,
                                        TextWrapped = true,
                                        TextTransparency = scope:Lerp(1, 0.1, intro),
                                        StrokeTransparency = transparency,
                                        MaxVisibleGraphemes = dialogueStates.VisibleGraphemes
                                    })
                                },
                                Styling = {
                                    Model = scope:Computed(function(use, scope: typeof(scope))
                                        if use(dialogueStates.HasModel) then
                                            local modelIntro = scope:Intro(12)
                                            local mergedIntro = scope:Lerp(0, modelIntro, intro)

                                            scope:Observer(dialogueStates.Model):onChange(function()
                                                modelIntro:setPosition(0)
                                            end)

                                            return scope:ModelDisplay({
                                                Size = UDim2.new(1, 0, 0, 480),
                                                Position = scope:Lerp(
                                                    UDim2.new(0.25, 0, 0, 120),
                                                    UDim2.new(0.15, 0, 0, 120),
                                                    modelIntro
                                                ),
                                                AnchorPoint = Vector2.new(0.5, 1),
                                                Model = dialogueStates.Model,
                                                CameraOffset = Vector3.new(0, 1, 0),
                                                CameraRotation = -0.25,
                                                ModelOffset = dialogueStates.ViewportOffset,
                                                CameraDistance = scope:Lerp(12, 11, mergedIntro),
                                                ImageTransparency = scope:Lerp(1, 0, mergedIntro),
                                                ShadowTransparency = scope:Lerp(1, 0, mergedIntro),
                                                ZIndex = -20000
                                            })
                                        end
                                    end),
                                    Window = shineParent:set(scope:New "Frame" {
                                        Size = scope:Lerp(
                                            UDim2.new(1, 64, 1, 48),
                                            scope:Lerp(
                                                UDim2.fromScale(1, 1),
                                                UDim2.new(1, 16, 1, 8),
                                                buttonStates.Spring
                                            ),
                                            intro
                                        ),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundTransparency = 1,

                                        [Children] = {
                                            scope:Wind({
                                                Position = scope:Lerp(
                                                    UDim2.fromScale(0.1, 1),
                                                    UDim2.fromScale(0, 1),
                                                    intro
                                                ),
                                                AnchorPoint = Vector2.new(0.25, 0.5),
                                                ImageTransparency = transparency,
                                                MirrorXAxis = true,
                                                ZIndex = 50,

                                                [Children] = scope:New "UIGradient" {
                                                    Color = scrollingGradient
                                                }
                                            }),
                                            scope:Wind({
                                                Position = scope:Lerp(
                                                    UDim2.fromScale(0.9, 1),
                                                    UDim2.fromScale(1, 1),
                                                    intro
                                                ),
                                                AnchorPoint = Vector2.new(0.75, 0.5),
                                                ImageTransparency = transparency,
                                                ZIndex = 50,

                                                [Children] = scope:New "UIGradient" {
                                                    Color = scrollingGradient,
                                                    Rotation = 180
                                                }
                                            }),
                                            scope:CompassCenter({
                                                Position = scope:Lerp(
                                                    UDim2.new(0.5, 0, 1, 24),
                                                    UDim2.fromScale(0.5, 1),
                                                    intro
                                                ),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                ImageTransparency = transparency,
                                                ZIndex = 50,

                                                [Children] = scope:New "UIGradient" {
                                                    Color = scrollingGradient,
                                                    Rotation = 90
                                                }
                                            }),

                                            InnerStroke = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundTransparency = transparency,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = Parameters.CornerRadius
                                                    },
                                                    scope:New "UIGradient" {
                                                        Color = Colors.Gradients.DarkGrey,
                                                        Rotation = 90
                                                    }
                                                }
                                            },
                                            StrokeShadow = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.Black,
                                                BackgroundTransparency = scope:Lerp(1, 0.25, intro),
                                                ZIndex = 10,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = Parameters.CornerRadius
                                                    },
                                                    scope:New "UIGradient" {
                                                        Transparency = NumberSequence.new(1, 0),
                                                        Rotation = 90
                                                    }
                                                }
                                            },
                                            Fill = scope:New "Frame" {
                                                Size = UDim2.new(1, -4, 1, -12),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                BackgroundColor3 = Colors.Black,
                                                BackgroundTransparency = transparency,
                                                ZIndex = 20,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = Parameters.CornerRadius - UDim.new(0, 2)
                                                    },
                                                    scope:New "UIGradient" {
                                                        Transparency = NumberSequence.new(0.25, 0),
                                                        Rotation = 90
                                                    },
                                                    LeftShine = scope:New "Frame" {
                                                        Size = UDim2.new(0.5, 0, 0, 80),
                                                        Position = UDim2.fromScale(0, 1),
                                                        AnchorPoint = Vector2.new(0, 1),
                                                        BackgroundTransparency = transparency,
                                                        ZIndex = 25,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = Parameters.CornerRadius - UDim.new(0, 2)
                                                            },
                                                            scope:New "UIGradient" {
                                                                Color = Colors.Gradients.DarkGrey,
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 1),
                                                                    NumberSequenceKeypoint.new(0.5, 1),
                                                                    NumberSequenceKeypoint.new(0.501, 0.8),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                }),
                                                                Rotation = 98
                                                            }
                                                        }
                                                    },
                                                    RightShine = scope:New "Frame" {
                                                        Size = UDim2.new(0.5, 0, 0, 80),
                                                        Position = UDim2.fromScale(1, 1),
                                                        AnchorPoint = Vector2.new(1, 1),
                                                        BackgroundTransparency = transparency,
                                                        ZIndex = 25,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = Parameters.CornerRadius - UDim.new(0, 2)
                                                            },
                                                            scope:New "UIGradient" {
                                                                Color = Colors.Gradients.DarkGrey,
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 1),
                                                                    NumberSequenceKeypoint.new(0.5, 1),
                                                                    NumberSequenceKeypoint.new(0.501, 0.8),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                }),
                                                                Rotation = 82
                                                            }
                                                        }
                                                    }
                                                }
                                            },
                                            scope:Stroke({
                                                Thickness = 2,
                                                Transparency = scope:Lerp(1, 0.15, intro),
                                                CornerRadius = Parameters.CornerRadius
                                            })
                                        }
                                    })
                                },
                                Overlay = {
                                    HirePreview = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(isVisible) or not use(hireStates.HasOffer) then
                                            return
                                        end

                                        return scope:UnitTooltip({
                                            Name = "HirePreview",
                                            Position = UDim2.new(1, 0, 0, -32),
                                            AnchorPoint = Vector2.new(1, 1),
                                            Data = hireStates.UnitData,
                                            HidePreview = true,
                                            ShowObtainments = false,
                                            UIScale = 1,
                                            ZIndex = 200
                                        })
                                    end),
                                    scope:DialogueHeader({
                                        Text = scope:Fallback(dialogueStates.Name, "???"),
                                        AnchorPoint = Vector2.new(0.125, 0.5),
                                        Gradient = gradient,
                                        Intro = intro,
                                        ZIndex = 100,

                                        [Children] = scope:New "UIScale" {
                                            Scale = 0.9
                                        }
                                    }),
                                    Instruction = scope:InstructionIcon({
                                        Position = UDim2.new(0.5, 0, 1, -12),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        DialogueStates = dialogueStates,
                                        Transparency = transparency
                                    })
                                }
                            })
                        }
                    })),
                    Choices = scope:Block({
                        Size = UDim2.fromOffset(752, 56),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 16),
                        ZIndex = 100000,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            if use(dialogueStates.HasChoices) then
                                local intro = scope:Intro(10)
                                local transparency = scope:Lerp(1, 0, intro)

                                return {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:Lerp(UDim.new(0, 24), UDim.new(), intro)
                                    },
                                    scope:ForPairs(
                                        scope:StableKeys(dialogueStates.Choices),
                                        function(use, scope: typeof(scope), index: number)
                                            local choiceBlock = scope:KeyOf(dialogueStates.Choices, index)
                                            local price = scope:KeyOf(choiceBlock, "Price")
                                            local actions = scope:KeyOf(choiceBlock, "Actions")

                                            local freeNextHire =
                                                scope:KeyOf(Dependencies.GamePlayerState, "FreeNextHire")
                                            local isFreeHire = scope:Computed(function(use, scope: typeof(scope))
                                                local actions = use(actions) or {}
                                                local firstAction = actions[1]
                                                if
                                                    typeof(firstAction) ~= "table"
                                                    or firstAction.Action ~= "SendGameRequest"
                                                then
                                                    return false
                                                end
                                                if
                                                    typeof(firstAction.Arguments) ~= "table"
                                                    or firstAction.Arguments[1] ~= "HireUnit"
                                                then
                                                    return false
                                                end

                                                local freeNextHire = use(freeNextHire) or 0
                                                return freeNextHire > 0
                                            end)

                                            local price = scope:Computed(function(use, scope: typeof(scope))
                                                if use(isFreeHire) then
                                                    return 0
                                                end
                                                return use(price)
                                            end)

                                            local hasPrice = scope:IsValid(price)

                                            return index,
                                                scope:Frame({
                                                    Size = UDim2.fromOffset(0, 56),
                                                    LayoutOrder = index,

                                                    [Children] = {
                                                        scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        },
                                                        scope:New "UISizeConstraint" {
                                                            MinSize = Vector2.new(240, 0)
                                                        },
                                                        PrimaryButton = scope:Computed(function(
                                                            use,
                                                            scope: typeof(scope)
                                                        )
                                                            if not use(hasPrice) then
                                                                return scope:PrimaryButton({
                                                                    Size = UDim2.fromScale(1, 1),
                                                                    Gradient = scope:Fallback(
                                                                        scope:KeyOf(choiceBlock, "Color"),
                                                                        gradient
                                                                    ),
                                                                    Text = scope:KeyOf(choiceBlock, "Choice"),
                                                                    TextSize = 22,
                                                                    BackgroundTransparency = transparency,
                                                                    TextTransparency = transparency,
                                                                    StrokeTransparency = transparency,

                                                                    [OnEvent("Activated")] = function()
                                                                        Actions.DialogueChoiceChosen(index)
                                                                    end
                                                                })
                                                            end
                                                        end),
                                                        BuyButton = scope:Computed(function(use, scope: typeof(scope))
                                                            if use(hasPrice) then
                                                                return scope:BuyButton({
                                                                    Size = UDim2.fromScale(1, 1),
                                                                    Gradient = scope:Fallback(
                                                                        scope:KeyOf(choiceBlock, "Color"),
                                                                        gradient
                                                                    ),
                                                                    BuyText = scope:KeyOf(choiceBlock, "Choice"),
                                                                    Price = price,
                                                                    Currency = scope:KeyOf(choiceBlock, "Currency"),
                                                                    TextSize = 22,
                                                                    BackgroundTransparency = transparency,
                                                                    TextTransparency = transparency,
                                                                    StrokeTransparency = transparency,
                                                                    Formatter = Utils.convertNumber,

                                                                    [OnEvent("Activated")] = function()
                                                                        Actions.DialogueChoiceChosen(index)
                                                                    end
                                                                })
                                                            end
                                                        end)
                                                    }
                                                })
                                        end
                                    )
                                }
                            end
                        end)
                    })
                }
            })
        end
    })

    table.insert(promptScope, function()
        if props.OnClose then
            props.OnClose()
        end
    end)

    return promptScope
end
