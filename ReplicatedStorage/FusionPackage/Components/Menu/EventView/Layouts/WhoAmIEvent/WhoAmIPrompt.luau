local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

const _CHOICE_COUNT = 4

local EventProcessor = require(Package.Components.Processors.Event)
local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    TextBox = require(Package.Components.Base.TextBox),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Checkered = require(Package.Components.Patterns.Checkered),
    YieldScreenTransition = require(Package.Components.HUD.ScreenTransition.Yield),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    DragonShine = require(Package.Components.Effects.DragonShine),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    DragonTag = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTag),
    DragonBackground = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonBackground),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel),
    WhoAmIEventBackground = require(Package.Components.Menu.EventView.Backgrounds.WhoAmIEvent)
}

type Properties = Prompt.Properties & {
    Hints: Fusion.UsedAs<{ string }>?,
    PossibleUnits: Fusion.UsedAs<{ string }>?,
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    Difficulty = "Normal",
    SinkInput = true,
    AlwaysEnabled = true,
    UniqueID = "WhoAmIPrompt"
}

local function getMockUnitSelectionData(possibleUnits: { string })
    local output = {}

    for _, unitName in possibleUnits do
        output[unitName] = { Asset = unitName }
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local eventStates = props.EventStates

    promptScope:YieldScreenTransition({
        Gradient = eventStates.Gradient
    })

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            -- States
            local hints = props.Hints
            local possibleUnits = props.PossibleUnits
            local osClock = scope:OsClock()

            local gameStates = {
                Round = scope:Value(0),
                EndTime = scope:Value(math.huge),
                IsVictory = scope:Value(),

                Units = possibleUnits,
                RoundTime = scope:KeyOf(eventStates.Info, "RoundTime"),
                RoundCount = scope:Length(hints),
                GuessedUnit = scope:Value(),
                CorrectUnit = scope:Value()
            }
            local isResultRevealed = scope:IsValid(gameStates.CorrectUnit)
            local isVictory = scope:IsEqual(gameStates.CorrectUnit, gameStates.GuessedUnit)
            local unitStates = scope:UnitProcessor({
                Asset = scope:Fallback(gameStates.CorrectUnit, "Template")
            })

            -- Styling
            local intro = scope:Intro(6)
            local revealIntro = scope:Intro(8, nil, nil, isResultRevealed)
            local revealSpring = scope:Spring(scope:Value(0), 8, 0.5)
            local effectParent = scope:Value()
            local gradient = eventStates.Gradient
            local brightGradient = scope:Output(Utils.overlay, gradient)
            local primaryColor = scope:TKeyOf(gradient, { "Keypoints", 1, "Value" }, Colors.Blue)
            local secondaryColor = scope:TKeyOf(gradient, { "Keypoints", 2, "Value" }, Colors.Blue)

            local guessesLeft = scope:Computed(function(use)
                local roundCount = use(gameStates.RoundCount) or 3
                local round = use(gameStates.Round) or 0
                return roundCount - round + 1
            end)

            scope:Observer(isResultRevealed):onChange(function()
                if peek(isResultRevealed) then
                    revealSpring:addVelocity(15)
                    scope:SparkleRing({
                        Size = UDim2.fromScale(0.75, 0.75),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = gradient,
                        Parent = effectParent
                    })
                else
                    revealIntro:setPosition(0)
                    intro:setPosition(0)
                end
            end)

            -- Functions
            local function endGame(isVictory: boolean)
                table.insert(
                    scope,
                    task.delay(1, function()
                        task.wait(3)
                        Components.YieldScreenTransition(Shared.Scope, {
                            Gradient = gradient
                        })
                        promptScope:doCleanup()
                    end)
                )
            end
            local function onGuess(unitName: string): boolean?
                local correctUnit: string? =
                    Actions.RequestEventReplica(scope, peek(eventStates.EventId), "Guess", unitName)
                if not correctUnit then
                    return
                end

                local isVictory = correctUnit == unitName
                gameStates.CorrectUnit:set(correctUnit)
                endGame(isVictory)
                return isVictory
            end
            local function promptUnitSelection()
                local unitSelectionData = getMockUnitSelectionData(possibleUnits)

                scope:UnitSelectionPrompt({
                    Title = "Who Am I?",
                    Assets = unitSelectionData,
                    Gradient = gradient,
                    HideUI = false,
                    UniqueID = "WhoAmIUnitSelection",

                    OnSelect = function(unitName: string)
                        gameStates.GuessedUnit:set(unitName)
                    end
                })
            end

            -- Game Thread
            table.insert(
                scope,
                task.spawn(function()
                    while peek(gameStates.Round) < peek(gameStates.RoundCount) do
                        local roundTime = peek(gameStates.RoundTime)
                        local startTime = os.clock()
                        local endTime = startTime + roundTime
                        gameStates.EndTime:set(endTime)
                        gameStates.Round:set(peek(gameStates.Round) + 1)
                        gameStates.GuessedUnit:set(nil)

                        repeat
                            task.wait()
                        until peek(gameStates.GuessedUnit) or os.clock() > endTime

                        local guessedUnit = peek(gameStates.GuessedUnit)
                        local isCorrect = onGuess(guessedUnit)
                        if isCorrect then
                            scope:PlaySound("GuessUnitCorrect")
                            return
                        else
                            scope:PlaySound("GuessUnitIncorrect")
                        end
                    end
                    gameStates.Round:set(4)
                    endGame(false)
                end)
            )

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 24),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                            PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 24), true),
                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 48), true),
                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
                        },
                        Header = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,

                            [Children] = {
                                Title = scope:StyledBlock({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                    Padding = UDim.new(0, 8),
                                    ZIndex = -10,

                                    Content = {
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = eventStates.DisplayName,
                                            TextSize = 72,
                                            TextGradient = Colors.Gradients.White,
                                            ZIndex = 10
                                        })
                                    },
                                    Styling = scope:DragonShine({
                                        Size = UDim2.new(1, 0, 0, 240),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = 0.5,
                                        ImageColor3 = primaryColor
                                    })
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromOffset(0, 24),
                                    AutomaticSize = Enum.AutomaticSize.X,
                                    Text = "Correctly the unit to win!",
                                    TextSize = 24,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Progress = scope:StyledIconLabel({
                            Icon = Images.Icons_26px.PortalLives,
                            Theme = "FutureGray",
                            Gradient = brightGradient,
                            PaddingRight = UDim.new(0, 8),
                            LayoutOrder = 5,
                            ZIndex = 10,

                            Content = scope:Block({
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, -6),
                                LayoutOrder = 100,

                                [Children] = scope:ForPairs(
                                    scope:Output(table.create, gameStates.RoundCount, true),
                                    function(use, scope: typeof(scope), index: number)
                                        local isEmpty = scope:IsLessThan(guessesLeft, index)

                                        return index,
                                            scope:Icon_26px({
                                                Icon = scope:Switch(isEmpty)({
                                                    [true] = Images.Icons_26px.EmptyPortalLife,
                                                    [false] = Images.Icons_26px.PortalLife
                                                }),
                                                ImageGradient = scope:Switch(isEmpty)({
                                                    [true] = Colors.Gradients.DarkGrey,
                                                    [false] = brightGradient
                                                }),
                                                ImageTransparency = props.ImageTransparency,
                                                LayoutOrder = index
                                            })
                                    end
                                )
                            }),
                            [Children] = scope:New "UIScale" {
                                Scale = 1.2
                            }
                        }),

                        Content = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:Block({
                                    Size = UDim2.new(0, 320, 1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Position = UDim2.new(0.5, -320, 0.5, 0),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 128),
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Theme = "PixelGradient",
                                            Gradient = gradient,
                                            Visible = scope:IsGreaterThan(gameStates.Round, 0),

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 16),
                                                    PaddingRight = UDim.new(0, 16)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = hints[1],
                                                    TextSize = 24,
                                                    TextXAlignment = Enum.TextXAlignment.Center,
                                                    TextWrapped = true,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                })
                                            }
                                        })
                                    }
                                }),
                                FeaturedUnit = effectParent:set(scope:ModelDisplay({
                                    Size = UDim2.fromOffset(1080, 1080),
                                    Model = unitStates.Model,
                                    ImageColor3 = scope:Lerp(Colors.Black, Colors.White, revealIntro),
                                    ImageTransparency = scope:Lerp(1, 0, intro),
                                    ShadowTransparency = scope:Lerp(1, 0, revealIntro),
                                    CameraRotation = scope:Lerp(0, math.pi * 2, revealIntro),
                                    GradientTransparency = NumberSequence.new(0),
                                    CameraDistance = scope:Lerp(16, 12, revealSpring)
                                })),
                                scope:Block({
                                    Size = UDim2.new(0, 320, 1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Position = UDim2.new(0.5, 320, 0.5, 0),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 128),
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Theme = "PixelGradient",
                                            Gradient = gradient,
                                            Visible = scope:IsGreaterThan(gameStates.Round, 1),

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 16),
                                                    PaddingRight = UDim.new(0, 16)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = hints[2],
                                                    TextSize = 24,
                                                    TextXAlignment = Enum.TextXAlignment.Center,
                                                    TextWrapped = true,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                })
                                            }
                                        }),
                                        scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Theme = "PixelGradient",
                                            Gradient = gradient,
                                            Visible = scope:IsGreaterThan(gameStates.Round, 2),
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 16),
                                                    PaddingRight = UDim.new(0, 16)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = hints[3],
                                                    TextSize = 24,
                                                    TextXAlignment = Enum.TextXAlignment.Center,
                                                    TextWrapped = true,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                })
                                            }
                                        })
                                    }
                                })
                            }
                        }),
                        Footer = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 100,

                            [Children] = {
                                scope:DragonOutlinedLabel({
                                    Icon = scope:Computed(function(use)
                                        if not use(isResultRevealed) then
                                            return Images.Icons_26px.Clock
                                        end
                                        if use(isVictory) then
                                            return Images.Icons_26px.Check
                                        end
                                        return Images.Icons_26px.Close
                                    end),
                                    Text = scope:Computed(function(use)
                                        if not use(isResultRevealed) then
                                            local osClock = use(osClock)
                                            local endTime = use(gameStates.EndTime)
                                            local timeLeft = math.max(endTime - osClock, 0)
                                            if timeLeft > 0 then
                                                local rounded = Utils.roundNumber(timeLeft, 1)
                                                return `You have {rounded}s to guess!`
                                            end
                                            return "Time's Up!"
                                        end
                                        if use(isVictory) then
                                            return "You Guessed Correctly!"
                                        end
                                        return "You Guessed Incorrectly..."
                                    end),
                                    BackgroundColor3 = scope:Computed(function(use)
                                        if not use(isResultRevealed) then
                                            return use(secondaryColor)
                                        end
                                        if use(isVictory) then
                                            return Colors.Green
                                        end
                                        return Colors.PlacementRed
                                    end)
                                }),
                                Choices = scope:ThemedBlock({
                                    Size = UDim2.fromOffset(800, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 12),
                                    Wraps = true,
                                    Theme = "Ink",
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 24),
                                            PaddingBottom = UDim.new(0, 24),
                                            PaddingLeft = UDim.new(0, 48),
                                            PaddingRight = UDim.new(0, 48)
                                        },
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "Which unit matches the given hint(s)?",
                                            TextSize = 24,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                        }),
                                        scope:PrimaryButton({
                                            Size = UDim2.fromOffset(280, 64),
                                            Text = "Select Unit",
                                            TextSize = 24,
                                            Gradient = gradient,
                                            Disabled = isResultRevealed,

                                            [OnEvent("Activated")] = promptUnitSelection
                                        })
                                    }
                                })
                            }
                        })
                    },
                    Styling = {
                        scope:WhoAmIEventBackground({
                            EventStates = eventStates,
                            IsEventView = false
                        }),
                        scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.75,
                            ZIndex = 10
                        })
                    },
                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill,
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        },
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }
                    }
                })
            })
        end
    }))
    return promptScope
end
