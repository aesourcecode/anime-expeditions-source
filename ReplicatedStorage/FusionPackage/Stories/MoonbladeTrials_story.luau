local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek

local Components = {
    TrialEntry = require(Package.Components.Menu.Quests.TrialEntry),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    MapProcessor = require(Package.Components.Processors.Map)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local selection = scope:Value("Ichigo")
    local locked = scope:Value(false)
    local opened = scope:Value(true)
    local empty = scope:Value(false)
    local status = scope:Value("Preview only: Select Stage reports the trial ID without entering a match.")
    local canvasSize = scope:Value(Vector2.new(1320, 830))
    local gradient = Colors.Gradients.Yellow
    local options = scope:Computed(function(use)
        if use(empty) then
            return {}
        end
        return {
            {
                TrialUnit = "Ichigo",
                Gamemode = "Trial",
                DisplayName = "Mirror of the False Moonblade",
                Description = "Win the original unit trial.",
                Available = true
            },
            {
                TrialUnit = "IchigoResurrection",
                Gamemode = "IchigoResurrection",
                FeaturedEquipment = "IchigoVastoEquipment",
                DisplayName = "Resurrection of the False Moonblade",
                Description = "Win moon blades trial",
                Available = not use(locked),
                UnavailableMessage = "Obtain the required unit to enter this trial."
            }
        }
    end)
    local mapName = scope:Switch(selection)({ Ichigo = "SpiritCity", IchigoResurrection = "HuecoMundo" })
    local gamemode = scope:Switch(selection)({ Ichigo = "Trial", IchigoResurrection = "IchigoResurrection" })
    local trialInfo = scope:Computed(function(use)
        return Dependencies.Information.UnitTrials:GetTrialInfo(use(selection)) or {}
    end)
    local mapStates = scope:MapProcessor({
        Gamemode = gamemode,
        MapName = mapName,
        Difficulty = "Hard",
        MapInfo = { Difficulties = { "Hard" }, Waves = {} },
        ActInfo = { Waves = {} }
    })
    mapStates = Utils.merge(mapStates, {
        EntryAllowed = true,
        Unlocked = true,
        HasStarMissions = false,
        StarMissionCount = 0,
        HasAssetBuffs = false,
        TeamPreset = scope:KeyOf(trialInfo, "TeamPreset"),
        GameModifiers = scope:KeyOf(trialInfo, "GameModifiers"),
        EnemyResistances = scope:KeyOf(trialInfo, "EnemyResistances"),
        FeaturedEquipment = scope:Switch(selection)({ IchigoResurrection = "IchigoVastoEquipment" }),
        GamemodeDisplayName = scope:Computed(function(use)
            return if use(selection) == "IchigoResurrection" then "Equipment Trial" else "Unit Trials"
        end),
        GamemodeGradient = gradient
    })

    scope:New "Frame" {
        Name = "MoonbladeTrialsStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target,
        [Children] = {
            Toolbar = scope:Block({
                Size = UDim2.new(1, -24, 0, 36),
                Position = UDim2.fromOffset(12, 8),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 36),
                        Text = "Reset / Reopen",
                        TextSize = 16,
                        Gradient = gradient,
                        [OnEvent("Activated")] = function()
                            selection:set("Ichigo")
                            locked:set(false)
                            empty:set(false)
                            opened:set(true)
                            status:set("Preview reset.")
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 36),
                        Text = "Toggle Locked",
                        TextSize = 16,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 1,
                        [OnEvent("Activated")] = function()
                            locked:set(not peek(locked))
                            selection:set("IchigoResurrection")
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 36),
                        Text = "Toggle Empty",
                        TextSize = 16,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 2,
                        [OnEvent("Activated")] = function()
                            empty:set(not peek(empty))
                        end
                    })
                }
            }),
            Canvas = scope:New "Frame" {
                Size = UDim2.new(1, 0, 1, -88),
                Position = UDim2.fromOffset(0, 48),
                BackgroundTransparency = 1,
                [Out("AbsoluteSize")] = canvasSize,
                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(opened) then
                        return
                    end
                    return scope:TrialEntry({
                        TrialUnit = selection,
                        Options = options,
                        MapStates = mapStates,
                        Gradient = gradient,
                        DeviceScale = scope:Computed(function(use)
                            local size = use(canvasSize)
                            return math.min(size.X / 1320, size.Y / 800)
                        end),
                        OnEnter = function(option)
                            status:set(`Would confirm: {option.DisplayName} | {option.TrialUnit} | {option.Gamemode}`)
                        end,
                        OnClose = function()
                            opened:set(false)
                            status:set("Closed. Use Reset / Reopen to restore the preview.")
                        end
                    })
                end)
            },
            Status = scope:StyledTextLabel({
                Size = UDim2.new(1, -32, 0, 32),
                Position = UDim2.new(0, 16, 1, -36),
                Text = status,
                TextSize = 16,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
