local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Gradient = require(Package.Colors.Gradients.Cthulhu)
local Images = require(Package.Images)
local State = require(Package.State)

local Children, OnEvent, Out = Fusion.Children, Fusion.OnEvent, Fusion.Out
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    ScopeVector = require(Package.Components.Decals.ScopeVector),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    EventData = require(script.Controller)
}

export type Navigation = {
    Navigate: (string) -> (),
    Enter: () -> ()
}

export type Properties = {
    EventStates: any,
    Data: Fusion.UsedAs<any>?,
    Preview: boolean?,
    OnAction: ((string) -> ())?,
    EffectiveScale: Fusion.UsedAs<number>?,
    OnReady: ((Navigation) -> ())?
}

local bodyFont = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
local labelFont = Font.fromName("Montserrat", Enum.FontWeight.Bold)
local WIDTH, HEIGHT = 1280, 820

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)

    -- States
    local page = scope:Value("Encounter")

    -- Event States
    local data = props.Data or scope:EventData(props)
    local bossTimer = scope:KeyOf(data, "Timer")
    local entryText = scope:KeyOf(data, "EntryText")
    local canEnter = scope:KeyOf(data, "CanEnter")
    local availability = scope:KeyOf(data, "Availability")
    local weaknessTitle = scope:KeyOf(data, "WeaknessTitle")
    local weaknessDescription = scope:KeyOf(data, "WeaknessDescription")

    -- Layout States
    local availableSize = scope:Value(Vector2.new(WIDTH, HEIGHT))
    local compositionSize = scope:Value(Vector2.new(WIDTH, HEIGHT))
    local compact = scope:Computed(function(use)
        return use(availableSize).X < 760
    end)
    local designSize = scope:Switch(compact)({
        [false] = Vector2.new(WIDTH, HEIGHT),
        [true] = Vector2.new(1024, 710)
    })
    local detailsWidth = scope:Switch(compact)({
        [false] = 610,
        [true] = 570
    })
    local detailsPosition = scope:Switch(compact)({
        [false] = UDim2.fromOffset(632, 62),
        [true] = UDim2.fromOffset(430, 14)
    })
    local deviceScale = props.EffectiveScale or scope:DeviceScale()
    local effectiveScale = scope:Computed(function(use)
        return math.max(use(compositionSize).X / use(designSize).X, 0.001)
    end)

    -- The story may supply a different inherited scale than EventView.
    local safePadding = {}
    for _, direction in { "Top", "Right", "Bottom" } do
        local inset = scope:InsetPadding(direction)
        safePadding[direction] = scope:Computed(function(use)
            return UDim.new(0, use(inset).Offset / math.max(use(deviceScale), 0.001))
        end)
    end

    -- Styling States
    local intro = scope:Intro(8)
    local availabilityColor = scope:Switch(canEnter)({
        [true] = Color3.fromRGB(198, 244, 173),
        [false] = Color3.fromRGB(199, 218, 207)
    })
    local viewport = scope:PropertyOf(workspace.CurrentCamera, "ViewportSize")
    local cameraFOV = scope:PropertyOf(workspace.CurrentCamera, "FieldOfView")
    local titleSize = scope:Switch(compact)({
        [false] = 80,
        [true] = 72
    })
    local ornamentSize = scope:Switch(compact)({
        [false] = UDim2.fromOffset(140, 140),
        [true] = UDim2.fromOffset(110, 110)
    })
    local portraitPosition = scope:Switch(compact)({
        [false] = UDim2.fromOffset(350, 425),
        [true] = UDim2.fromOffset(240, 383)
    })
    local portraitScale = scope:Computed(function(use)
        local height = use(viewport).Y
        local fov = math.rad(use(cameraFOV))
        local portraitHeight = if use(compact) then 470 else 630

        return portraitHeight * use(effectiveScale) / math.max(height, 1) * (14 * math.tan(fov / 2)) / 6
    end)
    local portraitOffset = scope:Computed(function(use)
        return CFrame.new(0, (1 - use(intro)) * -0.5, 0) * CFrame.Angles(0, -0.08, 0)
    end)

    -- Callbacks
    local function navigate(target: string)
        if target ~= "Encounter" and target ~= "Incantation" then
            return
        end

        page:set(target)

        if props.OnAction then
            props.OnAction(target)
        end
    end

    local function enter()
        if not peek(canEnter) then
            return
        end

        if props.OnAction then
            props.OnAction("Enter")
        end

        if not props.Preview then
            Actions.PromptEventStages()
        end
    end

    local function onModelCreated(_, model)
        model.Name = "CthulhuEventPortrait"
    end

    if props.OnReady then
        props.OnReady({
            Navigate = navigate,
            Enter = enter
        })
    end

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        LayoutOrder = 10,

        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            -- EventNavigation owns the left screen inset.
            scope:New "UIPadding" {
                PaddingTop = safePadding.Top,
                PaddingRight = safePadding.Right,
                PaddingBottom = safePadding.Bottom
            },
            scope:New "Frame" {
                Name = "SafeContent",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                [Out("AbsoluteSize")] = availableSize,

                [Children] = {
                    scope:New "Frame" {
                        Name = "Composition",
                        Size = scope:Computed(function(use)
                            local size = use(designSize)

                            return UDim2.fromOffset(size.X, size.Y)
                        end),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        [Out("AbsoluteSize")] = compositionSize,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = scope:Computed(function(use)
                                    local size = use(availableSize)
                                    local inherited = math.max(use(deviceScale), 0.001)
                                    local canvas = use(designSize)

                                    return math.min(1, size.X / (canvas.X * inherited), size.Y / (canvas.Y * inherited))
                                end)
                            },

                            -- The portrait is anchored scene artwork, outside the content
                            -- flow.
                            scope:ViewportModel({
                                Name = "Cthulhu",
                                Size = UDim2.fromOffset(600, 740),
                                Position = UDim2.new(0.25, 0, 0.35, 0),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Model = script:FindFirstChild("Art"),
                                Animated = true,
                                AnimationPriority = Enum.AnimationPriority.Idle,
                                Distance = 3,
                                Scale = portraitScale,
                                Offset = portraitOffset,
                                LightColor = Color3.fromRGB(163, 222, 190),
                                LightBrightness = 1.4,
                                OutlineColor = Color3.fromRGB(5, 24, 25),
                                OutlineTransparency = 0.3,

                                OnModelCreated = onModelCreated
                            }),

                            Details = scope:Block({
                                Name = "Details",
                                Size = scope:Computed(function(use)
                                    return UDim2.fromOffset(use(detailsWidth), 0)
                                end),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = detailsPosition,
                                Padding = UDim.new(0, 16),

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:Lerp(UDim.new(0, 36), UDim.new(), intro)
                                    },
                                    Header = scope:Block({
                                        Name = "Header",
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 0,

                                        [Children] = {
                                            Identity = scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, -8),

                                                [Children] = {
                                                    scope:StyledTextLabel({
                                                        Text = "World Boss",
                                                        TextSize = 24,
                                                        FontFace = labelFont,
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        TextColor3 = Color3.fromRGB(220, 232, 219)
                                                    }),
                                                    scope:StyledBlock({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        LayoutOrder = 10,

                                                        Content = scope:StyledTextLabel({
                                                            Text = "Ancient One",
                                                            TextSize = titleSize,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Heavy,
                                                                Enum.FontStyle.Italic
                                                            ),
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            TextGradient = Gradient,
                                                            GradientRotation = 90,
                                                            StrokeThickness = 5
                                                        }),

                                                        Styling = scope:ScopeVector({
                                                            Size = ornamentSize,
                                                            Position = UDim2.fromScale(1, 0.5),
                                                            AnchorPoint = Vector2.new(0.35, 0.5),
                                                            ImageColor3 = Color3.fromRGB(103, 209, 155),
                                                            ImageTransparency = 0.72
                                                        })
                                                    })
                                                }
                                            }),
                                            Timer = scope:EventTimer({
                                                EventStates = props.EventStates,
                                                TextSize = 22,
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),

                                    Tabs = scope:Block({
                                        Name = "Tabs",
                                        Size = UDim2.new(1, 0, 0, 58),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 10,

                                        [Children] = scope:ForPairs(
                                            { "Encounter", "Incantation" },
                                            function(use, scope, index, name)
                                                -- Styling
                                                local gradient = scope:Computed(function(use)
                                                    return if use(page) == name
                                                        then Gradient
                                                        else Colors.Gradients.DarkGrey
                                                end)

                                                -- Callbacks
                                                local function onActivated()
                                                    navigate(name)
                                                end

                                                return index,
                                                    scope:PrimaryButton({
                                                        Name = name .. "Tab",
                                                        Size = UDim2.new(0.5, -6, 1, 0),
                                                        Text = name,
                                                        TextSize = 26,
                                                        Gradient = gradient,
                                                        LayoutOrder = index,

                                                        [OnEvent("Activated")] = onActivated
                                                    })
                                            end
                                        )
                                    }),

                                    Briefing = scope:ThemedBlock({
                                        Name = "Briefing",
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Theme = "Outlined",
                                        Gradient = Gradient,
                                        BackgroundTransparency = 0.03,
                                        Padding = UDim.new(0, 16),
                                        LayoutOrder = 20,

                                        Content = scope:Computed(function(use, scope)
                                            local isIncantation = use(page) == "Incantation"

                                            return {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 22),
                                                    PaddingBottom = UDim.new(0, 22),
                                                    PaddingLeft = UDim.new(0, 24),
                                                    PaddingRight = UDim.new(0, 24)
                                                },
                                                Heading = scope:Block({
                                                    Name = "BriefingHeading",
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,

                                                    [Children] = {
                                                        Heading = scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = if isIncantation
                                                                then "Current Weakness"
                                                                else "Defeat the Ancient One",
                                                            TextSize = if isIncantation then 24 else 32,
                                                            TextColor3 = if isIncantation
                                                                then Color3.fromRGB(194, 222, 202)
                                                                else nil,
                                                            FontFace = if isIncantation then bodyFont else nil,
                                                            TextXAlignment = Enum.TextXAlignment.Left,
                                                            TextWrapped = true,
                                                            StrokeThickness = 2
                                                        }),
                                                        Subheading = scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = if isIncantation
                                                                then weaknessTitle
                                                                else "One wave  •  5 minutes  •  Up to 4 players",
                                                            TextSize = if isIncantation then 32 else 22,
                                                            TextColor3 = if isIncantation
                                                                then nil
                                                                else Color3.fromRGB(183, 232, 202),
                                                            FontFace = if isIncantation then nil else bodyFont,
                                                            TextXAlignment = Enum.TextXAlignment.Left,
                                                            TextWrapped = true,
                                                            StrokeThickness = 2,
                                                            LayoutOrder = 10
                                                        })
                                                    }
                                                }),
                                                Description = scope:EventDescription({
                                                    Name = "BattleDescription",
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    EventStates = {
                                                        DescriptionKeys = { 1 },
                                                        Descriptions = {
                                                            {
                                                                Text = if isIncantation
                                                                    then use(weaknessDescription)
                                                                    else "Begin with 100,000 yen. Farm income is disabled; each 25% HP breakthrough grants 50,000 yen.",
                                                                Item = if isIncantation then nil else "Yen"
                                                            }
                                                        }
                                                    },
                                                    TextSize = 24,
                                                    TextTransparency = 0,
                                                    FontFace = bodyFont,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    TextWrapped = true,
                                                    StrokeThickness = 2,
                                                    LayoutOrder = 10
                                                }),
                                                Hint = scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = if isIncantation
                                                        then "Weakness rotates every 6 hours. It stays fixed during your encounter."
                                                        else "Move out of eruption circles before they fill. Break the gaze on marked units to clear its curse.",
                                                    TextSize = 22,
                                                    TextColor3 = if isIncantation
                                                        then Color3.fromRGB(190, 202, 199)
                                                        else Color3.fromRGB(203, 212, 211),
                                                    FontFace = bodyFont,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    TextWrapped = true,
                                                    StrokeThickness = 2,
                                                    LayoutOrder = 20
                                                })
                                            }
                                        end)
                                    }),

                                    Footer = scope:Block({
                                        Name = "Footer",
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 12),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        LayoutOrder = 30,

                                        [Children] = {
                                            BossTimer = scope:StyledIconLabel({
                                                Name = "BossWindowTimer",
                                                Size = UDim2.new(1, 0, 0, 50),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                Theme = "BlackGradient",
                                                CornerRadius = UDim.new(0, 6),
                                                BackgroundTransparency = 0.1,
                                                Icon = Images.Icons_26px.Clock,
                                                IconSize = UDim2.fromOffset(26, 26),
                                                Text = bossTimer,
                                                TextSize = 22,
                                                TextWrapped = true,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = labelFont,
                                                StrokeThickness = 2,
                                                Padding = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16),
                                                LayoutOrder = 0
                                            }),
                                            Actions = scope:EventActions({
                                                Name = "EventActions",
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                EventStates = props.EventStates,
                                                Theme = "Black",
                                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                ButtonSize = UDim2.fromOffset(0, 64),
                                                ButtonTextSize = 24,
                                                LayoutOrder = 10,
                                                ButtonProps = {
                                                    Stages = {
                                                        Name = "EnterEncounter",
                                                        Size = UDim2.fromOffset(160, 64),
                                                        Text = entryText,
                                                        Disabled = scope:Not(canEnter),
                                                        [OnEvent("Activated")] = enter
                                                    },
                                                    Shop = { Text = "Shop" },
                                                    Quests = { Text = "Quests" }
                                                },
                                                OnAction = function(key, callback)
                                                    if key == "Stages" or not props.Preview then
                                                        callback()
                                                    elseif props.OnAction then
                                                        props.OnAction(key)
                                                    end
                                                end
                                            }),
                                            Status = scope:StyledIconLabel({
                                                Name = "Availability",
                                                Size = UDim2.fromOffset(0, 44),
                                                AutomaticSize = Enum.AutomaticSize.X,
                                                Theme = "Black",
                                                BackgroundTransparency = 0.1,
                                                StrokeTransparency = 1,
                                                Icon = Images.Icons_26px.BossWaves,
                                                IconGradient = scope:Output(ColorSequence.new, availabilityColor),
                                                Text = availability,
                                                TextSize = 22,
                                                FontFace = labelFont,
                                                TextColor3 = availabilityColor,
                                                Padding = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 16),
                                                LayoutOrder = 20
                                            })
                                        }
                                    })
                                }
                            })
                        }
                    }
                }
            }
        }
    }
end
