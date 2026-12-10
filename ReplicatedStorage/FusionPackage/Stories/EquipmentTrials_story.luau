local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    UnitTrialList = require(Package.Components.Menu.Quests.UnitTrialList),
    TrialView = require(Package.Components.Menu.Quests.TrialView),
    TrialEntry = require(Package.Components.Menu.Quests.TrialEntry),
    MapProcessor = require(Package.Components.Processors.Map)
}

-- Isolated navigation: entering a stage records an attribute, never starts a match.
return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local selection = scope:Value({ Category = "Unit", TrialUnit = "WeatheredSword" })
    local entry = scope:Value(nil)
    local locked = scope:Value(false)
    local root = scope:New "Frame" {
        Name = "EquipmentTrialsStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target
    }
    local options = scope:Computed(function(use)
        return {
            {
                TrialUnit = "WeatheredSword",
                Gamemode = "Trial",
                DisplayName = "The Blade That Would Not Break",
                Description = "Place 8th Sword near Reaper (Frenzied). Black Heart (Revived) can stun Reaper to trigger their retaliation chain. Use control and takedowns to hold the lane. Clear the trial to obtain Inept Oni's Nature.",
                FeaturedEquipment = "KenpachiEquipment2",
                PortraitAsset = "KenpachiEquipment2",
                Available = not use(locked),
                UnavailableMessage = "Requires 8th Sword (Berserk)"
            },
            {
                TrialUnit = "IchigoResurrection",
                Gamemode = "IchigoResurrection",
                DisplayName = "Resurrection of the False Moonblade",
                FeaturedEquipment = "IchigoVastoEquipment",
                PortraitAsset = "IchigoVastoEquipment",
                Available = true
            }
        }
    end)
    local selectedTrial = scope:KeyOf(selection, "TrialUnit")
    local selectedOption = scope:Computed(function(use)
        for _, option in use(options) do
            if option.TrialUnit == use(selectedTrial) then
                return option
            end
        end
    end)
    local categoryStates = {
        Category = "Unit",
        CategoryInfo = {},
        DisplayName = "Unit",
        CategoryQuests = {},
        QuestArray = {},
        HasClaimableQuests = false
    }
    local mapStates = scope:MapProcessor({
        Gamemode = scope:KeyOf(selectedOption, "Gamemode"),
        MapName = "SpiritCity",
        Difficulty = "Hard",
        MapInfo = { Difficulties = { "Hard" }, Waves = {} },
        ActInfo = { Waves = {} }
    })
    mapStates = Utils.merge(mapStates, {
        EntryAllowed = true,
        Unlocked = true,
        StarMissionCount = 0,
        HasAssetBuffs = false,
        GamemodeDisplayName = "Equipment Trial",
        GamemodeGradient = Colors.Gradients.Yellow,
        FeaturedEquipment = scope:KeyOf(selectedOption, "FeaturedEquipment")
    })
    local rewards = scope:Computed(function(use)
        return {
            {
                Asset = if use(selectedTrial) == "WeatheredSword" then "IneptKenpachiEquipment2" else "IneptMoonblade",
                Amount = 1,
                Chance = 100
            }
        }
    end)

    scope:Menu({
        Title = "Trials",
        Size = UDim2.fromOffset(1140, 680),
        Gradient = Colors.Gradients.Yellow,
        Parent = root,
        OnClose = function()
            selection:set({})
        end,
        HeaderChildren = scope:PrimaryButton({
            Size = UDim2.fromOffset(160, 40),
            Text = "Toggle Locked",
            TextSize = 18,
            [OnEvent("Activated")] = function()
                locked:set(not peek(locked))
            end
        }),
        [Children] = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 2),
                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4)
                    },
                    scope:UnitTrialList({
                        CategoryStates = categoryStates,
                        Selection = selection,
                        AdditionalTrials = options,
                        Gradient = Colors.Gradients.Yellow,
                        [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                    }),
                    scope:TrialView({
                        TrialUnit = selectedTrial,
                        CategoryStates = categoryStates,
                        Options = options,
                        MapStates = mapStates,
                        Rewards = rewards,
                        LayoutOrder = 10,
                        OnEnter = function(option)
                            entry:set(option.TrialUnit)
                        end
                    })
                }
            })
        }
    })
    scope:New "Frame" {
        Name = "EntryLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = scope:IsValid(entry),
        Parent = root,
        ZIndex = 100,
        [Children] = scope:Computed(function(use, scope: typeof(scope))
            if not use(entry) then
                return
            end
            return scope:TrialEntry({
                TrialUnit = entry,
                Options = options,
                MapStates = mapStates,
                Rewards = rewards,
                OnClose = function()
                    entry:set(nil)
                end,
                OnEnter = function(option)
                    root:SetAttribute("EnterRequested", option.TrialUnit)
                end
            })
        end)
    }
    table.insert(
        scope,
        scope:Observer(selection):onBind(function()
            root:SetAttribute("SelectedTrial", peek(selectedTrial))
        end)
    )
    table.insert(
        scope,
        scope:Observer(entry):onBind(function()
            root:SetAttribute("EntryTrial", peek(entry))
        end)
    )
    table.insert(
        scope,
        root:GetAttributeChangedSignal("SelectTrial"):Connect(function()
            selection:set({ Category = "Unit", TrialUnit = root:GetAttribute("SelectTrial") })
        end)
    )
    return function()
        scope:doCleanup()
    end
end
