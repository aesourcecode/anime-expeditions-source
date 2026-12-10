-- Used for Settings UI

return {
    {
        Category = "Audio",
        Settings = {
            "MusicVolume",
            "SoundVolume",
            "AmbientVolume",
            "MuteDuckQuacks"
        }
    },
    {
        Category = "Gameplay",
        Settings = {
            "RestartGame",
            "BackToLobby",
            "TeleportToSpawn",
            "AutoSkipWaves",
            "AutoVoteStart",
            "LockAutoReroll",
            "DisplayEndRewards",
            -- "DisplayStageCutscenes",
            "DisplayPinnedObjectives",
            "SelectOnPlacement",
            "PlacementMaxRange",
            "PathVisualizerEnabled",
            "AutoRetry",
            "AutoNext"
        }
    },
    {
        Category = "Graphics",
        Settings = {
            "CameraShakeEnabled",
            "DepthOfFieldEnabled",
            "LowDetailMode",
            "NightTimeEnabled",
            "EventThemeEnabled"
        }
    },
    {
        Category = "Units",
        Settings = {
            "OtherUnitsEnabled",
            "OtherUnitVFXEnabled",
            "OwnUnitVFXEnabled",
            "AbilityVFXEnabled",
            "UnitAuraEnabled",
            "TraitAuraEnabled",
            "BuffIndicatorsEnabled",
            "DamageIndicatorsEnabled",
            "DisplayPlacementHitboxes",
            "DisplayUnitCircles",
            "AutoPlacePhantoms",
            "StrictAutoUpgrade",
            "StrictPhantomPlacement",
            "PrioritizePhantomPlacement",
            "AutoUpgradeOnPlacement",
            "AutoAbilitiesOnPlacement",
            "LockFarmsOnPlacement",
            "AutoSellFarmsOnLastWave"
        }
    },
    {
        Category = "Enemies",
        Settings = {
            "DisplayHealthBars",
            "DisplayEnemyTags",
            "DisplayEnemyStatusEffects",
            "DisplayEnemyEffects"
        }
    },
    {
        Category = "Miscellaneous",
        Settings = {
            "UIScale",
            "OtherCosmeticEnabled",
            "OtherEmoteSFXEnabled",
            "FastSummon",
            "SummonMax",
            "GlobalMessagesEnabled",
            "AutoSellTraitUnits",
            "AreaHelpersEnabled",
            "FriendMarkersEnabled",
            "DisplayUpdateLog",
            "AutoSprint",
            "AllowFriendsToJoin"
        }
    },
    {
        Category = "Keybinds",
        InputType = "Keybind",
        Settings = {
            "ResetKeybinds"
        },
        Keybinds = {
            "Dash",
            "Sprint",
            "InteractPrompt",
            "ToggleShiftLock",
            "RotateUnit",
            "CancelUnitPlacement",
            "QuickPlacement",
            "UpgradeGameUnit",
            "AutoUpgradeGameUnit",
            "SellGameUnit",
            "ChangeGameUnitPriority",
            "ToggleAutoSkipWaves",
            "ToggleAutoUpgradeOnPlacement",
            "TogglePlay",
            "ToggleQuests",
            "ToggleAreas",
            "ToggleItemInventory",
            "ToggleUnitInventory",
            "ToggleUnitManager",
            "ToggleStageInfo",
            "ToggleEmoteWheel",
            "ToggleMountWheel"
        }
    },
    {
        Category = "Presets",
        Settings = {}
    },
    {
        Category = "Testing",
        RequiredRole = "Tester",
        Settings = {
            "ResetSettings",
            "ResetData"
        }
    }
}
