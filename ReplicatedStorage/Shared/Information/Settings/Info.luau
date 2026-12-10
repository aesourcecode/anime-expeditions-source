local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Images = require(FusionPackage:WaitForChild("Images"))
local Colors = require(FusionPackage:WaitForChild("Colors"))

return {
    MusicVolume = {
        DisplayName = "Music Volume",
        Description = "Adjusts all game music volume",

        InputType = "Slider",
        Min = 0,
        Max = 2,
        Step = 0.1
    },

    AmbientVolume = {
        DisplayName = "Ambient Volume",
        Description = "Adjusts all ambient volume",

        InputType = "Slider",
        Min = 0,
        Max = 2,
        Step = 0.1
    },

    SoundVolume = {
        DisplayName = "SFX Volume",
        Description = "Adjusts all game sound effect volume",

        InputType = "Slider",
        Min = 0,
        Max = 2,
        Step = 0.1
    },

    MuteDuckQuacks = {
        DisplayName = "Mute Duck Quacks",
        Description = "Hidden duckies quack when you're close. Turn this on to silence them"
    },

    RestartGame = {
        DisplayName = "Restart Game",
        Description = "End your current game and restart",

        InputType = "Action",
        Action = "GameRestart",
        Icon = Images.Icons_26px.Change,
        Gradient = Colors.Gradients.Yellow,
        ActiveGameRequired = true
    },

    BackToLobby = {
        DisplayName = "Back To Lobby",
        Description = "Leave your current game and return to lobby",

        InputType = "Action",
        Action = "GameReturnLobby",
        Icon = Images.Icons_26px.Cancel,
        Gradient = Colors.Gradients.Red,
        GameRequired = true
    },

    TeleportToSpawn = {
        DisplayName = "Teleport To Spawn",
        Description = "Go to your current map's spawn point",

        InputType = "Action",
        Action = "TeleportToSpawn",
        Icon = Images.Icons_26px.Person,
        Gradient = Colors.Gradients.Grey
    },

    AutoSkipWaves = {
        DisplayName = "Auto Skip Waves",
        Description = "Automatically vote to skip waves"
    },

    AutoVoteStart = {
        DisplayName = "Auto Vote Start",
        Description = "Automatically vote to start games"
    },

    LockAutoReroll = {
        DisplayName = "Lock Auto Reroll",
        Description = "Keep auto rerolling or opening after releasing the button. Hold to start, then click again to stop."
    },

    DisplayEndRewards = {
        DisplayName = "Show Match End Rewards",
        Description = "Show reward pop-ups after matches"
    },

    DisplayStageCutscenes = {
        DisplayName = "Display Stage Cutscenes",
        Description = "Show stage cutscenes."
    },

    PrioritizePhantomPlacement = {
        DisplayName = "Prioritize Phantom Placement",
        Description = "Prioritize placing Phantom units over auto upgrading units."
    },

    LockFarmsOnPlacement = {
        DisplayName = "Lock Farms On Placement",
        Description = "Lock farm units on Placement"
    },

    AutoSellFarmsOnLastWave = {
        DisplayName = "Auto-Sell Farms on Last Wave",
        Description = "Automatically sell farm units when the final wave starts"
    },

    PathVisualizerEnabled = {
        DisplayName = "Display Path Visualizers",
        Description = "Display path visualizers in-game"
    },

    SelectOnPlacement = {
        DisplayName = "Select Unit on Placement",
        Description = "Automatically select placed units"
    },

    PlacementMaxRange = {
        DisplayName = "Show Max Range on Placement",
        Description = "Show units' max range when placing"
    },

    CameraShakeEnabled = {
        DisplayName = "Show Camera Shake",
        Description = "Show camera shake effects"
    },

    DepthOfFieldEnabled = {
        DisplayName = "Show Depth of Field",
        Description = "Show Depth of Field effects"
    },

    LowDetailMode = {
        DisplayName = "Low Detail Mode",
        Description = "Greatly reduce game visual details"
    },

    NightTimeEnabled = {
        DisplayName = "Night Time Enabled",
        Description = "Swap between Day and Night lighting"
    },

    EventThemeEnabled = {
        DisplayName = "Event Theme Enabled",
        Description = "Swap between Event and Default theme"
    },

    OtherUnitsEnabled = {
        DisplayName = "Show Others' Units",
        Description = "Show other players' unit models"
    },

    OtherUnitVFXEnabled = {
        DisplayName = "Show Others' Unit VFX",
        Description = "Show other players' unit attack effects"
    },

    OwnUnitVFXEnabled = {
        DisplayName = "Show Own Unit VFX",
        Description = "Show your own unit attack effects"
    },

    AbilityVFXEnabled = {
        DisplayName = "Show Ability Effects",
        Description = "Show Ability effects"
    },

    AutoAbilitiesOnPlacement = {
        DisplayName = "Auto Abilities on Placement",
        Description = "Enables Auto Abilities on placed units. Some abilities may still require player interaction."
    },

    UnitAuraEnabled = {
        DisplayName = "Show Unit Aura VFX",
        Description = "Show unit aura effects"
    },

    TraitAuraEnabled = {
        DisplayName = "Show Trait Aura VFX",
        Description = "Show trait aura effects"
    },

    BuffIndicatorsEnabled = {
        DisplayName = "Show Buff Indicators",
        Description = "Show unit buff indicators"
    },

    DamageIndicatorsEnabled = {
        DisplayName = "Show Damage Indicators",
        Description = "Show unit damage indicators"
    },

    DisplayPlacementHitboxes = {
        DisplayName = "Display Placement Hitboxes",
        Description = "Display hitboxes of units while placing units"
    },

    DisplayUnitCircles = {
        DisplayName = "Display Unit Circles",
        Description = "Display circle indicators under placed units"
    },

    DisplayEnemyTags = {
        DisplayName = "Show Enemy Modifiers",
        Description = "Show modifier icons on enemy health bars"
    },
    DisplayEnemyStatusEffects = {
        DisplayName = "Show Enemy Status Effects",
        Description = "Show status effect icons on enemy health bars"
    },

    DisplayEnemyEffects = {
        DisplayName = "Show Enemy Effects",
        Description = "Shows visual indicators for enemies with modifiers applied"
    },

    DisplayHealthBars = {
        DisplayName = "Display Health Bars",
        Description = "Display enemy health bars"
    },

    OtherCosmeticEnabled = {
        DisplayName = "Show Others' Cosmetic",
        Description = "Show other players' cosmetic"
    },

    OtherEmoteSFXEnabled = {
        DisplayName = "Play Others' Emote SFX",
        Description = "Play other players' emote sound effects"
    },

    GlobalMessagesEnabled = {
        DisplayName = "Show Global Chat Messages",
        Description = "Show global chat messages in chat"
    },

    AutoSellTraitUnits = {
        DisplayName = "Auto-Sell Units with Traits",
        Description = "Include units with traits when auto-selling"
    },

    FriendMarkersEnabled = {
        DisplayName = "Friend Markers",
        Description = "Show screen-edge portraits pointing toward off-screen friends in the lobby"
    },

    AreaHelpersEnabled = {
        DisplayName = "Show Area Helpers",
        Description = "Show labeled icons for each lobby area"
    },

    AutoUpgradeOnPlacement = {
        DisplayName = "Auto-Upgrade Placed Units",
        Description = "Automatically enable auto-upgrade for placed units"
    },

    StrictAutoUpgrade = {
        DisplayName = "Strict Auto-Upgrade Priority",
        Description = "Fully upgrade higher-priority units before upgrading lower-priority ones"
    },

    StrictPhantomPlacement = {
        DisplayName = "Strict Phantom Placement",
        Description = "Place phantoms in the order they were placed"
    },

    AutoPlacePhantoms = {
        DisplayName = "Auto-Place Phantoms",
        Description = "Automatically place phantoms when you don't have enough Yen"
    },

    AllowFriendsToJoin = {
        DisplayName = "Allow Friends to Join",
        Description = "Let your friends join your game session"
    },

    FastSummon = {
        DisplayName = "Fast Summon",
        Description = "Display summon results as slots instead of fullscreen pop-ups"
    },

    SummonMax = {
        DisplayName = "Summon Max Amount",
        Description = "Summon maximum affordable amount at once (up to 50)"
    },

    UIScale = {
        DisplayName = "UI Scale",
        Description = "Adjust the size of all UI elements",

        InputType = "Slider",
        Min = 0.8,
        Max = 1.2,
        Step = 0.01
    },

    DisplayPinnedObjectives = {
        DisplayName = "Display Pinned Objectives",
        Description = "Show pinned quests and recipes in the lobby and during matches"
    },
    DisplayUpdateLog = {
        DisplayName = "Display Update Log on Login",
        Description = "Display the newest update log on login"
    },

    AutoSprint = {
        DisplayName = "Auto Sprint",
        Description = "Automatically sprint without holding the sprint key"
    },

    AutoRetry = {
        DisplayName = "Auto Retry",
        Description = "Automatically restart the game"
    },
    AutoNext = {
        DisplayName = "Auto Next",
        Description = "Automatically start the next stage"
    },

    ResetKeybinds = {
        DisplayName = "Reset Keybinds",
        Description = "Reset all keybinds to their default",
        InputType = "Action",
        Action = "ResetKeybinds",
        Icon = Images.Icons_26px.Change,
        Gradient = Colors.Gradients.Red
    },

    -- Testing
    ResetSettings = {
        DisplayName = "Reset Settings",
        Description = "Reset all settings to their default values",
        InputType = "Action",
        Action = "Testing_ResetSettings",
        Icon = Images.Icons_26px.Change,
        Gradient = Colors.Gradients.Red,
        RequiredRole = "Tester"
    },

    ResetData = {
        DisplayName = "Reset Data",
        Description = "Completely reset all player data (Irreversible!)",
        InputType = "Action",
        Action = "Testing_ResetData",
        Icon = Images.Icons_26px.Change,
        Gradient = Colors.Gradients.Red,
        RequiredRole = "Tester"
    }
}
