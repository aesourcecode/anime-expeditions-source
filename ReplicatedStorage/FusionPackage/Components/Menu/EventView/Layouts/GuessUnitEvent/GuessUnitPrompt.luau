local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

const CHOICE_COUNT = 4

local EventProcessor = require(Package.Components.Processors.Event)
local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    YieldScreenTransition = require(Package.Components.HUD.ScreenTransition.Yield),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    DragonBackground = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonBackground),
    DragonPrimaryText = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryText),
    DragonHighlight1Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight1Text),
    DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel)
}

type Properties = Prompt.Properties & {
    Difficulty: Fusion.UsedAs<string>?,
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    Difficulty = "Normal",
    SinkInput = true
}

local function getRandomSkin(random: Random, unitName: string): string?
    local skins = Dependencies.Information.Skins
    local allowedSkins = {}

    for skinName, skinInfo in skins do
        if not skinInfo.Unit then
            continue
        end
        if not Dependencies.Information:IsUnitAllowed(skinInfo.Unit, unitName) then
            continue
        end

        table.insert(allowedSkins, skinName)
    end
    if #allowedSkins > 0 then
        return allowedSkins[random:NextInteger(1, #allowedSkins)]
    end
end

local function getRandomUnits(random: Random, types: { string }, usedUnits: { [string]: true }?)
    local units = Dependencies.Information.Units
    local unitNames = Utils.Table.Keys(units)
    local random = Random.new()
    random:Shuffle(unitNames)

    local output, usedUnits = {}, usedUnits or {}

    for _, unitName in unitNames do
        if #output >= CHOICE_COUNT then
            break
        end
        if usedUnits[unitName] then
            continue
        end

        local unitInfo = units[unitName]
        if unitInfo.Hidden then
            continue
        end

        -- Ensure unevo/evo aren't in the same pool, as their auras aren't visible in
        -- ViewportGuis
        local unevoName = Dependencies.Information.Evolutions:GetUnevolvedUnit(unitName)
        if usedUnits[unevoName] then
            continue
        end

        local evoName = Dependencies.Information.Evolutions:GetFirstEvolvedUnit(unitName)
        if usedUnits[evoName] then
            continue
        end

        -- Ensure units that have same display name aren't in the same pool
        local displayName = unitInfo.DisplayName or unitName
        if usedUnits[displayName] then
            continue
        end

        local randomType = types[random:NextInteger(1, #types)]
        local entry = { Asset = unitName }

        if randomType == "Skin" then
            entry.Skin = getRandomSkin(random, unitName)
        elseif randomType == "Shiny" then
            entry.Shiny = true
        end
        table.insert(output, entry)
        usedUnits[unitName], usedUnits[displayName] = true, true
    end
    return output, usedUnits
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
            local difficultyParams = scope:TKeyOf(eventStates.Info, { "Difficulties", props.Difficulty }, {})

            local gameStates = {
                Round = scope:Value(0),
                RoundStart = scope:Value(os.clock()),
                IsVictory = scope:Value(),

                Units = scope:Value({}),
                DisplayedUnit = scope:Value(),
                CorrectIndex = scope:Value(),
                GuessedIndex = scope:Value(),
                RoundTime = scope:KeyOf(difficultyParams, "RoundTime"),
                RoundCount = scope:KeyOf(difficultyParams, "Rounds"),
                UnitTypes = scope:KeyOf(difficultyParams, "Types"),
                IsShinyIncluded = scope:KeyOf(difficultyParams, "IncludeShiny")
            }
            local hasGuess = scope:IsValid(gameStates.GuessedIndex)
            local isGuessCorrect = scope:IsEqual(gameStates.GuessedIndex, gameStates.CorrectIndex)
            local unitStates = scope:UnitProcessor({
                Data = gameStates.DisplayedUnit
            })

            local osClock = scope:OsClock()
            local endTime = scope:Computed(function(use)
                local roundTime = use(gameStates.RoundTime) or 1
                local roundStart = use(gameStates.RoundStart) or 0
                return roundStart + roundTime
            end)
            local hasTimeLeft = scope:Computed(function(use)
                local osClock = use(osClock)
                local endTime = use(endTime)
                return osClock < endTime
            end)

            local loadedUnit = scope:Value()
            local isUnitLoaded = scope:IsEqual(loadedUnit, unitStates.Asset)

            scope:Observer(unitStates.Model):onBind(function()
                local model = peek(unitStates.Model)
                if not model then
                    loadedUnit:set(nil)
                    return
                end

                local unitName = peek(unitStates.Asset)
                loadedUnit:set(unitName)
            end)

            -- Styling
            local intro = scope:Intro(6)
            local revealIntro = scope:Intro(8, nil, nil, hasGuess)
            local revealSpring = scope:Spring(scope:Value(0), 8, 0.5)
            local effectParent = scope:Value()

            scope:Observer(hasGuess):onChange(function()
                if peek(hasGuess) then
                    revealSpring:addVelocity(15)
                    scope:SparkleRing({
                        Size = UDim2.fromScale(0.75, 0.75),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = ColorSequence.new(Colors.DragonYellow),
                        Parent = effectParent
                    })
                else
                    revealIntro:setPosition(0)
                    intro:setPosition(0)
                end
            end)

            -- Functions
            local function onGuess(index: number)
                gameStates.GuessedIndex:set(index)
            end
            local function endGame(isVictory: boolean)
                gameStates.IsVictory:set(isVictory)

                table.insert(
                    scope,
                    task.delay(1, function()
                        Actions.FireEventReplica(
                            peek(eventStates.EventId),
                            "GameResult",
                            peek(props.Difficulty),
                            isVictory
                        )

                        task.wait(3)
                        Components.YieldScreenTransition(Shared.Scope, {
                            Gradient = eventStates.Gradient
                        })
                        promptScope:doCleanup()
                    end)
                )
            end

            -- Game Thread
            table.insert(
                scope,
                task.spawn(function()
                    local types = peek(gameStates.UnitTypes)
                    local random = Random.new()
                    local usedUnits = {}

                    while peek(gameStates.Round) < peek(gameStates.RoundCount) do
                        local roundTime = peek(gameStates.RoundTime)

                        gameStates.Round:set(peek(gameStates.Round) + 1)
                        gameStates.GuessedIndex:set(nil)
                        gameStates.RoundStart:set(nil)

                        local randomUnits = getRandomUnits(random, types, usedUnits)
                        local correctIndex = random:NextInteger(1, #randomUnits)
                        local randomUnitData = randomUnits[correctIndex]
                        gameStates.DisplayedUnit:set(randomUnitData)

                        repeat
                            task.wait()
                        until peek(loadedUnit) == peek(randomUnitData.Asset)

                        local startTime = os.clock()
                        local endTime = startTime + roundTime

                        gameStates.Units:set(randomUnits)
                        gameStates.CorrectIndex:set(correctIndex)
                        gameStates.RoundStart:set(startTime)

                        repeat
                            task.wait()
                        until peek(gameStates.GuessedIndex) or os.clock() > endTime

                        local guessedIndex = peek(gameStates.GuessedIndex)
                        if not guessedIndex then
                            guessedIndex = 0
                            gameStates.GuessedIndex:set(guessedIndex)
                        end

                        if guessedIndex == correctIndex then
                            scope:PlaySound("GuessUnitCorrect")
                        else
                            scope:PlaySound("GuessUnitIncorrect")
                            endGame(false)
                            return
                        end
                        if peek(gameStates.Round) < peek(gameStates.RoundCount) then
                            task.wait(3)
                        end
                    end
                    endGame(true)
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
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:DragonHighlight1Text({
                                    Text = "GUESS THAT UNIT!",
                                    TextSize = 96
                                }),
                                scope:DragonPrimaryText({
                                    Size = UDim2.fromOffset(0, 24),
                                    AutomaticSize = Enum.AutomaticSize.X,
                                    Text = scope:Output(
                                        string.format,
                                        "Correctly guess all %i rounds to win!",
                                        gameStates.RoundCount
                                    ),
                                    TextSize = 32
                                }),
                                Progress = scope:ThemedBlock({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    Wraps = true,
                                    Theme = "Ink",
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8),
                                            PaddingLeft = UDim.new(0, 64),
                                            PaddingRight = UDim.new(0, 64)
                                        },
                                        scope:ForPairs(
                                            scope:Output(table.create, gameStates.RoundCount, true),
                                            function(use, scope: typeof(scope), index: number)
                                                local cornerRadius = UDim.new(0, 4)
                                                local state = scope:Computed(function(use)
                                                    local round = use(gameStates.Round)
                                                    if index == round then
                                                        return "Current"
                                                    elseif index < round then
                                                        return "Completed"
                                                    end
                                                    return "Inactive"
                                                end)

                                                return index,
                                                    scope:Frame({
                                                        Size = UDim2.fromOffset(64, 18),
                                                        BackgroundColor3 = scope:Switch(state)({
                                                            Current = Colors.DragonYellow,
                                                            Completed = Colors.DragonYellow,
                                                            Inactive = Colors.Black
                                                        }),
                                                        BackgroundTransparency = scope:Switch(state)({
                                                            Current = 0,
                                                            Completed = 0.5,
                                                            Inactive = 0.5
                                                        }),

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = cornerRadius
                                                            },
                                                            scope:Stroke({
                                                                Thickness = 2,
                                                                Inset = 2,
                                                                CornerRadius = cornerRadius
                                                            }),
                                                            scope:Stroke({
                                                                Thickness = 2,
                                                                Inset = 4,
                                                                Transparency = 0.75,
                                                                CornerRadius = cornerRadius
                                                            })
                                                        }
                                                    })
                                            end
                                        )
                                    }
                                })
                            }
                        }),
                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:DragonOutlinedLabel({
                                    Icon = scope:Computed(function(use)
                                        if not use(hasGuess) then
                                            return Images.Icons_26px.Clock
                                        end
                                        if use(isGuessCorrect) then
                                            return Images.Icons_26px.Check
                                        end
                                        return Images.Icons_26px.Close
                                    end),
                                    Text = scope:Computed(function(use)
                                        if not use(isUnitLoaded) then
                                            return "Loading Unit..."
                                        end
                                        if not use(hasGuess) then
                                            local osClock = use(osClock)
                                            local endTime = use(endTime)
                                            local timeLeft = math.max(endTime - osClock, 0)
                                            if timeLeft > 0 then
                                                local rounded = Utils.roundNumber(timeLeft, 1)
                                                return `You have {rounded}s to guess!`
                                            end
                                            return "Time's Up!"
                                        end
                                        if use(isGuessCorrect) then
                                            return "You Guessed Correctly!"
                                        end
                                        return "You Guessed Incorrectly..."
                                    end),
                                    BackgroundColor3 = scope:Computed(function(use)
                                        if not use(hasGuess) then
                                            return Colors.DragonOrange
                                        end
                                        if use(isGuessCorrect) then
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
                                        scope:DragonPrimaryText({
                                            Size = UDim2.new(1, 0, 0, 24),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Text = "Which of the following names belongs to this unit?",
                                            TextSize = 32
                                        }),
                                        scope:ForPairs(
                                            table.create(CHOICE_COUNT, true),
                                            function(use, scope: typeof(scope), index: number)
                                                local unitName = scope:TKeyOf(gameStates.Units, { index, "Asset" })
                                                local assetStates = scope:AssetInfoProcessor(unitName)

                                                return index,
                                                    scope:DragonSecondaryButton({
                                                        Size = UDim2.fromOffset(280, 72),
                                                        Text = scope:Switch(isUnitLoaded)({
                                                            Default = assetStates.DisplayName,
                                                            [false] = "Loading..."
                                                        }),
                                                        ImageColor3 = scope:Computed(function(use)
                                                            local guessedIndex = use(gameStates.GuessedIndex)
                                                            local correctIndex = use(gameStates.CorrectIndex)

                                                            if not guessedIndex then
                                                                return Colors.DragonSecondaryOrange
                                                            end
                                                            if index == correctIndex then
                                                                return Colors.DeepGreen
                                                            end
                                                            if guessedIndex == index then
                                                                return Colors.Red
                                                            end
                                                            return Colors.LightGray
                                                        end),
                                                        Disabled = scope:Computed(function(use)
                                                            local guessedIndex = use(gameStates.GuessedIndex)
                                                            local correctIndex = use(gameStates.CorrectIndex)
                                                            return index ~= correctIndex
                                                                and guessedIndex
                                                                and guessedIndex ~= index
                                                        end),
                                                        Tag = scope:Computed(function(use)
                                                            local guessedIndex = use(gameStates.GuessedIndex)
                                                            local correctIndex = use(gameStates.CorrectIndex)
                                                            if guessedIndex and index == correctIndex then
                                                                return "CORRECT!"
                                                            end
                                                            if guessedIndex == index then
                                                                return "WRONG!"
                                                            end
                                                        end),
                                                        Interactable = scope:Computed(function(use)
                                                            local guessedIndex = use(gameStates.GuessedIndex)
                                                            return guessedIndex == nil
                                                        end),
                                                        LayoutOrder = 100 + index,

                                                        [OnEvent("Activated")] = function()
                                                            onGuess(index)
                                                        end
                                                    })
                                            end
                                        )
                                    }
                                })
                            }
                        })
                    },
                    Styling = {
                        scope:DragonBackground({}),

                        effectParent:set(scope:ModelDisplay({
                            Size = UDim2.fromScale(1, 0.75),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Model = unitStates.Model,
                            ImageColor3 = scope:Lerp(Colors.Black, Colors.White, revealIntro),
                            ImageTransparency = scope:Lerp(1, scope:Lerp(0.25, 0, revealIntro), intro),
                            ShadowTransparency = scope:Lerp(1, 0, revealIntro),
                            CameraRotation = scope:Lerp(0, math.pi * 2, revealIntro),
                            GradientTransparency = NumberSequence.new(0),
                            CameraDistance = scope:Lerp(12, 8, revealSpring),
                            ZIndex = 10,

                            [Children] = scope:New "UIAspectRatioConstraint" {
                                AspectRatio = 1.5
                            }
                        }))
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
