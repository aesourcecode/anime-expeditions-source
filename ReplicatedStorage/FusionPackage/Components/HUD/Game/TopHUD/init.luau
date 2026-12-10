local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    Block = require(Package.Components.Base.Block),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    BossHealth = require(Package.Components.HUD.Game.TopHUD.BossHealth),
    TutorialStep = require(Package.Components.Processors.TutorialStep),
    IntermissionDisplay = require(Package.Components.HUD.Game.TopHUD.IntermissionDisplay),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel),
    EnemyCountLabel = require(Package.Components.HUD.Game.TopHUD.EnemyCountLabel),
    GameTimeLabel = require(Package.Components.HUD.Game.TopHUD.GameTimeLabel)
}
local GamemodeComponents = {
    TopHUD = {
        Expedition = require(Package.Components.Gamemodes.Expedition.TopHUD),
        KaijuEvent = require(Package.Components.Gamemodes.KaijuEvent.TopHUD),
        SoulFurnace = require(Package.Components.Gamemodes.SoulFurnace.TopHUD)
    }
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local gameStates = Shared.GameStates
    local gamemodeComponent = scope:Switch(gameStates.Gamemode)(GamemodeComponents.TopHUD)

    local hasBaseHealth = scope:IsValid(gameStates.BaseHealth, "number")
    local hasMaxBaseHealth = scope:IsValid(gameStates.MaxBaseHealth, "number")
    local hasBaseShield = scope:IsGreaterThan(gameStates.BaseShield, 0)
    local _hasGameTime = scope:IsValid(gameStates.GameTime, "number")
    local hasEndTime = scope:IsValid(gameStates.EndTime, "number")
    local hasTotalPlacementCap = scope:IsValid(gameStates.TotalPlacementCap, "number")

    -- In expeditions, hide waves outside of Defense nodes
    local hasWave =
        scope:And(scope:IsValid(gameStates.CurrentWave, "number"), scope:GetState("TopHUD_WaveVisible", true))

    -- Encounter (set by encounter extensions such as the 4th Gate)
    local encounterName = scope:KeyOf(Dependencies.GameState, "EncounterName")
    local encounterStage = scope:KeyOf(Dependencies.GameState, "EncounterStage")
    local encounterStageCount = scope:KeyOf(Dependencies.GameState, "EncounterStageCount")
    local hasEncounter = scope:IsValid(encounterName)
    local hasEncounterStage =
        scope:And(scope:IsValid(encounterStage, "number"), scope:IsValid(encounterStageCount, "number"))

    -- Modifiers
    local upgradeCap = scope:KeyOf(Dependencies.GameModifiers, "UpgradeCap")
    local hasUpgradeCap = scope:IsValid(upgradeCap)

    -- Tutorial
    local tutorialStep = scope:TutorialStep()

    -- Styling
    local intro = scope:Intro(12)
    local deviceScale = scope:DeviceScale()
    local hideLabels = scope:Value(false)
    local _absoluteLabelContentSize = scope:Value()
    local viewportSize = scope:ViewportSize()
    local freeTopBarSize = scope:GetState("FreeTopBarSize")
    local freeTopBarPosition = scope:GetState("FreeTopBarPosition")
    local yPos = scope:KeyOf(freeTopBarPosition, "Y")

    local maxContentWidth = scope:Computed(function(use, scope: typeof(scope))
        local freeTopBarPosition = use(freeTopBarPosition) or Vector2.zero
        local freeTopBarSize = use(freeTopBarSize) or Vector2.zero
        local viewportSize = use(viewportSize) or Vector2.one

        local halfWidth = viewportSize.X / 2
        local topBarX = freeTopBarPosition.X
        local freeWidth = 2 * (halfWidth - topBarX)
        return freeWidth
    end)

    return scope:Block({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = scope:Computed(function(use, scope: typeof(scope))
            -- Real TopBar Y position incorrect for some reason...
            local yPos = 12 -- use(yPos) or 0
            return UDim2.new(0.5, 0, 0, yPos)
        end),
        AnchorPoint = Vector2.new(0.5, 0),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        Padding = scope:Lerp(UDim.new(), UDim.new(0, 24), deviceScale),
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(scope:Lerp(UDim.new(), UDim.new(0, 32), deviceScale), UDim.new(0, 0), intro)
            },
            Labels = scope:Block({
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local maxContentWidth = use(maxContentWidth) or 0
                    return UDim2.fromOffset(maxContentWidth, 44)
                end),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = scope:Block({
                    Size = scope:Computed(function(use, scope: typeof(scope))
                        local deviceScale = use(deviceScale)
                        return UDim2.fromScale(1, deviceScale)
                    end),
                    AutomaticSize = Enum.AutomaticSize.None,
                    VerticalAlignment = Enum.VerticalAlignment.Top,

                    [Children] = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Top,
                        Padding = UDim.new(0, 8),
                        Wraps = true,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            BaseHealth = scope:Computed(function(use, scope: typeof(scope))
                                if
                                    use(hasBaseHealth)
                                    and not use(hasMaxBaseHealth)
                                    and TutorialHUD.IsRevealed(use(tutorialStep), "BaseHealth")
                                then
                                    return scope:IconLabel({
                                        Icon = scope:Switch(hasBaseShield)({
                                            [false] = Images.Icons_26px.Heart,
                                            [true] = Images.Icons_26px.Shield
                                        }),
                                        Text = gameStates.BaseHealth,
                                        Label = "Health",
                                        Gradient = scope:Switch(hasBaseShield)({
                                            [false] = Colors.Gradients.Green,
                                            [true] = Colors.Gradients.BrightBlue
                                        }),
                                        GradientRotation = 45,
                                        LayoutOrder = 10,

                                        LabelContent = scope:Computed(function(use, scope: typeof(scope))
                                            if use(hasBaseShield) then
                                                local shieldText =
                                                    scope:Output(string.format, "+ %i", gameStates.BaseShield)

                                                return scope:StyledTextLabel({
                                                    Size = UDim2.fromOffset(0, 22),
                                                    AutomaticSize = Enum.AutomaticSize.X,
                                                    Text = shieldText,
                                                    TextSize = 22,
                                                    StrokeTransparency = 0.35,
                                                    LayoutOrder = 10,

                                                    [Children] = scope:StyledTextLabel({
                                                        Size = UDim2.fromOffset(0, 22),
                                                        AutomaticSize = Enum.AutomaticSize.X,
                                                        Text = shieldText,
                                                        TextSize = 22,
                                                        StrokeTransparency = 1,
                                                        TextGradient = Colors.Gradients.BrightBlue,
                                                        GradientRotation = 90
                                                    })
                                                })
                                            end
                                        end)
                                    })
                                end
                            end),
                            Wave = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasWave) and TutorialHUD.IsRevealed(use(tutorialStep), "Wave") then
                                    return scope:IconLabel({
                                        Icon = Images.Icons_26px.Compass,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local currentWave = use(gameStates.CurrentWave)
                                            local maxWave = use(gameStates.MaxWave)
                                            if maxWave then
                                                return `{currentWave} / {maxWave}`
                                            end
                                            return `{currentWave}`
                                        end),
                                        Label = "Wave",
                                        HideLabel = hideLabels,
                                        Color = Colors.Blue,
                                        LayoutOrder = 20
                                    })
                                end
                            end),
                            Encounter = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasEncounter) then
                                    return scope:IconLabel({
                                        Icon = Images.Icons_26px.Portal,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            if use(hasEncounterStage) then
                                                return `{use(encounterStage)} / {use(encounterStageCount)}`
                                            end
                                            return use(encounterName)
                                        end),
                                        Label = scope:Computed(function(use, scope: typeof(scope))
                                            return if use(hasEncounterStage) then use(encounterName) else "Encounter"
                                        end),
                                        HideLabel = hideLabels,
                                        Gradient = Colors.Gradients.FourthGate,
                                        GradientRotation = 45,
                                        LayoutOrder = 25
                                    })
                                end
                            end),
                            EnemyCount = scope:EnemyCountLabel({
                                Visible = scope:Computed(function(use)
                                    return TutorialHUD.IsRevealed(use(tutorialStep), "EnemyCount")
                                end),
                                HideLabel = hideLabels,
                                LayoutOrder = 30
                            }),
                            GameTime = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasEndTime) or not TutorialHUD.IsRevealed(use(tutorialStep), "GameTime") then
                                    return
                                end

                                return scope:GameTimeLabel({
                                    HideLabel = hideLabels,
                                    LayoutOrder = 40
                                })
                            end),
                            TimeLeft = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasEndTime) then
                                    return
                                end

                                return scope:IconLabel({
                                    Icon = Images.Icons_26px.Clock,
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local sessionTime = use(gameStates.GameTime) or os.time()
                                        local endTime = use(gameStates.EndTime) or 0
                                        local timeLeft = math.max(endTime - sessionTime, 0)
                                        return Utils.formatTimeHMS(timeLeft)
                                    end),
                                    Label = "Time Left",
                                    HideLabel = hideLabels,
                                    Color = Colors.LightYellow,
                                    ShineOnChange = false,
                                    LayoutOrder = 50
                                })
                            end),
                            UpgradesLeft = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasUpgradeCap) then
                                    local totalUpgrades = scope:Computed(function(use, scope: typeof(scope))
                                        local gameUnits = use(Dependencies.GameUnits) or {}
                                        local output = 0

                                        for _, gameUnitData in gameUnits do
                                            local gameUnitData = use(gameUnitData) or {}
                                            if use(gameUnitData.IsPhantom) then
                                                continue
                                            end
                                            if use(gameUnitData.Unupgradeable) then
                                                continue
                                            end

                                            local owner = use(gameUnitData.Owner)
                                            if owner ~= Players.LocalPlayer then
                                                continue
                                            end

                                            local upgrade = use(gameUnitData.Upgrade) or 0
                                            output += upgrade
                                        end
                                        return output
                                    end)

                                    return scope:IconLabel({
                                        Icon = Images.Icons_26px.Upgrade,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local totalUpgrades = use(totalUpgrades) or os.time()
                                            local upgradeCap = use(upgradeCap) or 1
                                            return string.format("%i / %i", totalUpgrades, upgradeCap)
                                        end),
                                        Label = "Upgrades",
                                        HideLabel = hideLabels,
                                        Color = Colors.Orange,
                                        LayoutOrder = 60
                                    })
                                end
                            end),
                            PlacementsLeft = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasTotalPlacementCap) then
                                    local totalPlacements = scope:Computed(function(use, scope: typeof(scope))
                                        local gameUnits = use(Dependencies.GameUnits) or {}
                                        local isGlobal = use(gameStates.IsGlobalPlacementCap)
                                        local output = 0

                                        for _, gameUnitData in gameUnits do
                                            local gameUnitData = use(gameUnitData) or {}
                                            if use(gameUnitData.IsClone) then
                                                continue
                                            end

                                            if not isGlobal then
                                                local owner = use(gameUnitData.Owner)
                                                if owner ~= Players.LocalPlayer then
                                                    continue
                                                end
                                            end

                                            output += 1
                                        end
                                        return output
                                    end)

                                    return scope:IconLabel({
                                        Icon = Images.Icons_26px.Person,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local totalPlacements = use(totalPlacements) or os.time()
                                            local totalPlacementCap = use(gameStates.TotalPlacementCap) or 1
                                            return string.format("%i / %i", totalPlacements, totalPlacementCap)
                                        end),
                                        Label = "Units",
                                        HideLabel = hideLabels,
                                        Color = Colors.Orange,
                                        LayoutOrder = 60
                                    })
                                end
                            end)
                        }
                    })
                })
            }),
            Other = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    GamemodeComponent = scope:Construct(gamemodeComponent, {
                        LayoutOrder = 10
                    }),
                    scope:BossHealth({
                        LayoutOrder = 20
                    }),
                    scope:IntermissionDisplay({
                        LayoutOrder = 30,
                        ZIndex = 10
                    })
                }
            })
        }
    })
end
