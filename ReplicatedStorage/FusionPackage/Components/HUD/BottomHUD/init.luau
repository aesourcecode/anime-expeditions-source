local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    Message = require(Package.Components.HUD.Message),
    YenMessage = require(Package.Components.HUD.Game.YenMessage),
    PlayerExpBar = require(Package.Components.HUD.BottomHUD.PlayerExpBar),
    TouchControls = require(Package.Components.HUD.BottomHUD.TouchControls),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar),
    CurrencyLabel = require(Package.Components.HUD.BottomHUD.CurrencyLabel),
    AbilityInputLabel = require(Package.Components.HUD.BottomHUD.AbilityInputLabel),
    QuickPlacementLabel = require(Package.Components.HUD.BottomHUD.QuickPlacementLabel),
    YenManagementButton = require(Package.Components.HUD.BottomHUD.YenManagementButton),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel),
    TutorialPrompt = require(Package.Components.Prompts.Tutorial),
    SmallMenuButton = require(Package.Components.Base.Button.MenuButton.Small),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    HasCommandAccess = require(Package.Components.Processors.HasCommandAccess),
    AmountPrompt = require(Package.Components.Prompts.Amount),
    HotbarCurrencySelectionPrompt = require(Package.Components.Prompts.HotbarCurrencySelection),
    GameIntermissionProcessor = require(Package.Components.Processors.GameIntermission),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor),
    FishingHUDProfile = require(Package.Components.Fishing.FishingHUDProfile),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = {
    SelectedHotbarIndex: Fusion.UsedAs<number?>,
    Visible: Fusion.UsedAs<boolean>?,

    OnSlotActivated: ((slotIndex: number) -> nil)?,
    [any]: any
}
local DefaultProperties: Properties = {
    Visible = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local intermissionStates = scope:GameIntermissionProcessor()
    local resultData = scope:KeyOf(Dependencies.SessionData, "GameResults")
    local hasResultData = scope:IsValid(resultData, "table")
    local isInParty = scope:IsValid(Dependencies.PartyData, "table")
    local eventId = scope:KeyOf(Dependencies.GameState, "Parameters", "EventId")
    local gamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
    local tutorialStep = scope:TutorialStep()

    -- Gamemode Components
    local eventDirectory = scope:ChildOf(Package.Components.Gamemodes, eventId)
    local gamemodeDirectory = scope:ChildOf(Package.Components.Gamemodes, gamemode)
    local hotbarConstructor = scope:Fallback(
        scope:ChildOf(eventDirectory, "Hotbar"),
        scope:ChildOf(gamemodeDirectory, "Hotbar"),
        Components.Hotbar
    )
    local expBarConstructor = scope:Fallback(
        scope:ChildOf(eventDirectory, "ExpBar"),
        scope:ChildOf(gamemodeDirectory, "ExpBar"),
        Components.PlayerExpBar
    )
    local contentConstructor =
        scope:Fallback(scope:ChildOf(eventDirectory, "BottomHUD"), scope:ChildOf(gamemodeDirectory, "BottomHUD"))
    local currenciesConstructor =
        scope:Fallback(scope:ChildOf(eventDirectory, "Currencies"), scope:ChildOf(gamemodeDirectory, "Currencies"))

    -- Yen
    local isYenManagementAllowed = scope:Or(
        scope:HasCommandAccess(),
        scope:KeyOf(Dependencies.GameState, "Parameters", "Settings", "YenManagement")
    )
    local playerYen = scope:Fallback(Shared.Yen, 0)
    local yenSpring = scope:Tween(playerYen, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
    local yenPrompt

    scope:Observer(isYenManagementAllowed):onChange(function()
        if not yenPrompt then
            return
        end
        yenPrompt:doCleanup()
        yenPrompt = nil
    end)

    -- Tutorial
    local gameTutorial = scope:KeyOf(Dependencies.GameState, "Tutorial")
    local tutorialPages = scope:KeyOf(Dependencies.Information.Tutorials, gameTutorial)
    local hasTutorial = scope:IsValid(tutorialPages, "table")

    -- Placement
    local isUnitManagementAllowed = scope:KeyOf(Dependencies.HotbarState, "UnitManagement")
    local replacingUnit = scope:GetState("ReplacingHotbarUnit")
    local isReplacingUnit = scope:IsValid(replacingUnit)

    -- Mobile
    local preferredInput = scope:PreferredInput()
    local placementState = scope:GetState("PlacementState")
    local isMobilePlacing =
        scope:And(scope:IsEqual(preferredInput, Enum.PreferredInput.Touch), scope:IsValid(placementState))

    -- Fishing
    local fishingStates = scope:FishingProcessor()
    local isFishingEventActive = scope:TKeyOf(Shared.AllEventStates, { "Summer2026Event", "IsActive" })
    local isExpedition = scope:IsEqual(Shared.GameStates.Gamemode, "Expedition")

    -- Functions
    local function promptCurrencySelection()
        Actions.ToggleMenu("HotbarCurrencySelection")
    end
    local function promptYenManagement()
        local promptScope = innerScope(scope, Fusion, State, Components)
        local amount = promptScope:Value(peek(playerYen))

        yenPrompt = scope:AmountPrompt({
            Value = amount,
            Min = 1,
            Max = Dependencies.Information.MaxYen,

            Title = "Set Yen",
            Gradient = Colors.Gradients.Yen,
            Icon = Images.Icons_26px.Yen,
            Text = scope:Computed(function(use, scope: typeof(scope))
                return `How much yen would you like to have?`
            end),
            SubText = scope:Computed(function(use, scope: typeof(scope))
                local amount = use(amount)
                return `(New Amount: {Constants.Yen}{Utils.formatNumber(amount)})`
            end),
            PlaceholderText = `({1} - {Utils.formatNumber(Dependencies.Information.MaxYen)}})`,
            OnAccept = function()
                Actions.Game_SetYen(peek(amount))
            end,
            OnCancel = function() end,
            OnClose = function()
                promptScope:doCleanup()
                yenPrompt = nil
            end
        })
    end

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 16),

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill,
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                },
                scope:New "UIScale" {
                    Scale = scope:DeviceScale()
                },
                scope:New "UIPadding" {
                    PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), false),
                    PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 16), false),
                    PaddingRight = scope:InsetPadding("Right", UDim.new(0, 16), false)
                },
                Left = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 0.25
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 16),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                },
                                Fishing = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(isFishingEventActive) or use(isExpedition) then
                                        return
                                    end

                                    local function toggleFishingRod()
                                        Actions.FireNode("FISHING_TOGGLE_ROD", "FireSelf")
                                    end

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 190,

                                        [Children] = {
                                            scope:ForPairs({ "Fishing", "FishingRod" }, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                menu: string
                                            )
                                                return index,
                                                    scope:SmallMenuButton({
                                                        Menu = menu,
                                                        LayoutOrder = index + 100,

                                                        [Keys.Tooltip] = scope:Switch(menu)(
                                                            Constants.MenuDisplayNames,
                                                            menu
                                                        ),
                                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                        OnActivated = function()
                                                            if menu == "FishingRod" then
                                                                toggleFishingRod()
                                                            else
                                                                Actions.ToggleMenu(menu)
                                                            end
                                                        end
                                                    })
                                            end)
                                        }
                                    })
                                end),
                                SmallMenuButtons = scope:Computed(function(use, scope: typeof(scope))
                                    if
                                        not use(Shared.IsInGame)
                                        or not TutorialHUD.IsRevealed(use(tutorialStep), "MatchMenus")
                                    then
                                        return
                                    end

                                    local menuButtons = scope:Computed(function(use, scope: typeof(scope))
                                        local output = { "ItemInventory", "Quests" }

                                        if use(isUnitManagementAllowed) then
                                            table.insert(output, 1, "UnitInventory")
                                        end
                                        if use(isInParty) then
                                            table.insert(output, "Events")
                                            table.insert(output, "Play")
                                        end
                                        return output
                                    end)

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 200,

                                        [Children] = {
                                            scope:ForPairs(menuButtons, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                menu: string
                                            )
                                                return index,
                                                    scope:SmallMenuButton({
                                                        Menu = menu,
                                                        LayoutOrder = index + 100,

                                                        [Keys.Tooltip] = scope:Switch(menu)(
                                                            Constants.MenuDisplayNames,
                                                            menu
                                                        ),
                                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                        OnActivated = function()
                                                            if menu == "Summon" then
                                                                Actions.TeleportToArea(menu)
                                                            else
                                                                Actions.ToggleMenu(menu)
                                                            end
                                                        end
                                                    })
                                            end)
                                        }
                                    })
                                end),
                                CornerButtons = scope:Block({
                                    FillDirection = Enum.FillDirection.Vertical,
                                    Padding = UDim.new(0, 8),
                                    LayoutOrder = 1000,

                                    [Children] = {
                                        Tutorial = scope:Computed(function(use, scope: typeof(scope))
                                            if
                                                not use(hasTutorial)
                                                or not TutorialHUD.IsRevealed(use(tutorialStep), "MatchMenus")
                                            then
                                                return
                                            end

                                            return scope:DarkIconButton({
                                                Size = UDim2.fromOffset(48, 48),
                                                Icon = Images.Icons_26px.Question,
                                                LayoutOrder = 10,

                                                [Keys.Tooltip] = "Tutorial",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = function()
                                                    scope:TutorialPrompt({
                                                        Pages = tutorialPages
                                                    })
                                                end
                                            })
                                        end)
                                    }
                                })
                            }
                        })
                    }
                }),
                Center = scope:Block({
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 50,

                    [Children] = {
                        props[Children],

                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 0.5
                        },
                        Content = scope:Computed(function(use, scope: typeof(scope))
                            if use(isMobilePlacing) then
                                return
                            end

                            return {
                                Fishing = scope:Computed(function(use, scope: typeof(scope))
                                    if use(Shared.PlayerFishingState) ~= "Reeling" then
                                        return
                                    end

                                    return {
                                        Actions = scope:Block({
                                            Size = UDim2.new(1, 0, 0, 48),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 16),
                                            LayoutOrder = -100,

                                            [Children] = {
                                                scope:PrimaryButton({
                                                    Size = UDim2.fromOffset(180, 48),
                                                    Gradient = Colors.Gradients.Grey,
                                                    Text = "Cancel",
                                                    TextSize = 22,

                                                    [OnEvent("Activated")] = function()
                                                        Actions.FireNode("FISH_CANCEL_REEL", "FireServer")
                                                    end
                                                })
                                            }
                                        })
                                    }
                                end),
                                Lobby = scope:Computed(function(use, scope: typeof(scope))
                                    if use(Shared.IsInGame) or use(isReplacingUnit) then
                                        return
                                    end

                                    local hotbarCurrencies =
                                        scope:KeyOf(Dependencies.PlayerData, "Settings", "HotbarCurrencies")

                                    return {
                                        Currencies = scope:Block({
                                            Size = UDim2.new(1, 0, 0, 36),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 16),
                                            LayoutOrder = 20,

                                            [Children] = {
                                                scope:ForPairs(
                                                    scope:StableKeys(hotbarCurrencies),
                                                    function(use, scope: typeof(scope), index: number)
                                                        local currency = scope:KeyOf(hotbarCurrencies, index)

                                                        return index,
                                                            scope:CurrencyLabel({
                                                                Currency = currency,
                                                                Visible = scope:Computed(function(use)
                                                                    return TutorialHUD.EarlyCurrencies[use(currency)]
                                                                            == true
                                                                        or TutorialHUD.IsRevealed(
                                                                            use(tutorialStep),
                                                                            "Currencies"
                                                                        )
                                                                end),
                                                                LayoutOrder = index
                                                            })
                                                    end
                                                ),

                                                scope:DarkIconButton({
                                                    Size = UDim2.fromOffset(36, 36),
                                                    Icon = Images.Icons_26px.Settings,
                                                    Visible = scope:Computed(function(use)
                                                        return TutorialHUD.IsRevealed(use(tutorialStep), "Currencies")
                                                    end),
                                                    LayoutOrder = 100,

                                                    [Keys.Tooltip] = "Customize",
                                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                                    [OnEvent("Activated")] = promptCurrencySelection
                                                })
                                            }
                                        })
                                    }
                                end),
                                Game = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(Shared.IsInGame) or use(isReplacingUnit) then
                                        return
                                    end

                                    local hasYen = scope:IsValid(Shared.Yen)

                                    return {
                                        scope:QuickPlacementLabel({
                                            LayoutOrder = -10
                                        }),
                                        scope:AbilityInputLabel({
                                            LayoutOrder = -5
                                        }),

                                        Yen = scope:Computed(function(use, scope: typeof(scope))
                                            if
                                                not use(hasYen) or not TutorialHUD.IsRevealed(use(tutorialStep), "Yen")
                                            then
                                                return
                                            end

                                            return {
                                                scope:YenMessage(props),

                                                scope:Message({
                                                    Whitelist = { "Yen" },
                                                    LayoutOrder = 10
                                                }),

                                                GameCurrencies = scope:Block({
                                                    Size = UDim2.new(1, 0, 0, 36),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                    Padding = UDim.new(0, 16),
                                                    LayoutOrder = 20,

                                                    [Children] = {
                                                        -- Left of Yen, since Yen's
                                                        -- management button and income
                                                        -- sit on its right.
                                                        Gamemode = scope:Construct(currenciesConstructor, {
                                                            LayoutOrder = -10
                                                        }),
                                                        Yen = scope:CurrencyLabel({
                                                            Currency = "Yen",
                                                            Amount = yenSpring,

                                                            Styling = scope:Block({
                                                                Size = UDim2.new(1, 0, 0, 36),
                                                                AutomaticSize = Enum.AutomaticSize.None,
                                                                Position = UDim2.new(1, 16, 0.5, 0),
                                                                AnchorPoint = Vector2.new(0, 0.5),
                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                Padding = UDim.new(0, 8),

                                                                [Children] = {
                                                                    scope:YenManagementButton({}),

                                                                    Income = scope:IconLabel({
                                                                        Icon = Images.Icons_26px.Yen,
                                                                        Gradient = Colors.Gradients.Yen,
                                                                        Label = "next wave",
                                                                        Text = scope:Computed(function(
                                                                            use,
                                                                            scope: typeof(scope)
                                                                        )
                                                                            local yenIncome = use(
                                                                                intermissionStates.YenIncome
                                                                            ) or 0
                                                                            return `+{Utils.formatNumber(yenIncome)}`
                                                                        end),
                                                                        Visible = scope:Computed(function(use)
                                                                            return use(
                                                                                intermissionStates.IsIntermission
                                                                            ) == true and TutorialHUD.IsRevealed(
                                                                                use(tutorialStep),
                                                                                "YenIncome"
                                                                            )
                                                                        end),
                                                                        LayoutOrder = 10,

                                                                        [Children] = scope:New "UIPadding" {
                                                                            PaddingLeft = scope:Spring(
                                                                                scope:Switch(
                                                                                    intermissionStates.IsIntermission
                                                                                )({
                                                                                    [false] = UDim.new(),
                                                                                    [true] = UDim.new(0, 24)
                                                                                }),
                                                                                12
                                                                            )
                                                                        }
                                                                    })
                                                                }
                                                            })
                                                        })
                                                    }
                                                })
                                            }
                                        end),

                                        Actions = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(hasResultData) then
                                                return
                                            end

                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 16),
                                                LayoutOrder = 15,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 8),
                                                        PaddingBottom = UDim.new(0, 8)
                                                    },
                                                    scope:PrimaryButton({
                                                        Size = UDim2.fromOffset(180, 48),
                                                        Gradient = Colors.Gradients.Gold,
                                                        Text = "Game Results",
                                                        TextSize = 22,

                                                        [OnEvent("Activated")] = function()
                                                            Actions.ToggleMenu("GameResults")
                                                        end
                                                    })
                                                }
                                            })
                                        end)
                                    }
                                end),
                                CancelReplacing = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(isReplacingUnit) then
                                        return
                                    end

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 16),
                                        LayoutOrder = 25,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingBottom = UDim.new(0, 56 + 16)
                                            },
                                            scope:PrimaryButton({
                                                Size = UDim2.fromOffset(180, 48),
                                                Gradient = Colors.Gradients.Grey,
                                                Text = "Cancel",
                                                TextSize = 22,

                                                [OnEvent("Activated")] = function()
                                                    replacingUnit:set(nil)
                                                end
                                            })
                                        }
                                    })
                                end),
                                Hotbar = scope:Construct(hotbarConstructor, {
                                    Visible = props.Visible,
                                    OnSlotActivated = props.OnSlotActivated,
                                    OnSlotSwapped = props.OnSlotSwapped,
                                    LayoutOrder = 30
                                }),
                                Gamemode = scope:Construct(contentConstructor, {
                                    LayoutOrder = 15
                                }),
                                ExpBar = scope:Computed(function(use, scope: typeof(scope))
                                    if not TutorialHUD.IsRevealed(use(tutorialStep), "XPBar") then
                                        return
                                    end

                                    return scope:Construct(expBarConstructor, {
                                        Size = UDim2.fromOffset(800, 12),
                                        Level = scope:KeyOf(Dependencies.PlayerData, "Level"),
                                        Exp = scope:KeyOf(Dependencies.PlayerData, "Exp"),
                                        LayoutOrder = 40
                                    })
                                end)
                            }
                        end),
                        TouchControls = scope:Computed(function(use, scope: typeof(scope))
                            if not use(isMobilePlacing) then
                                return
                            end

                            local placementState = use(placementState)
                            local unitStates: UnitProcessor.State = placementState.UnitStates

                            local isPlacingPhantom =
                                scope:And(scope:Not(unitStates.HasSufficientYen), placementState.IsPhantomAllowed)

                            return scope:TouchControls({
                                Inputs = scope:Switch(isPlacingPhantom)({
                                    [false] = { "PlaceGameUnit", "RotateUnit", "CancelUnitPlacement" },
                                    [true] = { "PlaceGamePhantom", "RotateUnit", "CancelUnitPlacement" }
                                }),
                                LayoutOrder = 50
                            })
                        end)
                    }
                }),
                Right = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    LayoutOrder = 100,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 0.25
                        },
                        Fishing = scope:Computed(function(use, scope: typeof(scope))
                            if
                                not use(isFishingEventActive)
                                or use(isExpedition)
                                or not use(Shared.IsFishingRodEquipped)
                            then
                                return
                            end

                            return scope:FishingHUDProfile({
                                FishingStates = fishingStates,
                                LayoutOrder = 100
                            })
                        end)
                    }
                })
            }
        })
    })
end
