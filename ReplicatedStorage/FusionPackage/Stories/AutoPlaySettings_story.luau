local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local Codec = require(ReplicatedStorage.Shared.Information.AutoPlayPresetCodec)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local ShareCode = require(ReplicatedStorage.Shared.Information.AutoPlayShareCode)
local State = require(Package.State)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AutoPlaySettings = require(Package.Components.Menu.AutoPlaySettings),
    SlotPrompt = require(Package.Components.Menu.AutoPlaySettings.AutoPlaySlotSettingsPrompt),
    SharingPrompt = require(Package.Components.Menu.AutoPlaySettings.PresetSharingPrompt)
}

local function fixture()
    local data = AutoPlayUtils:GetDefaultData()
    data.Presets[1].Name = "Wave 15 Support"
    data.Presets[1].DefaultName = false
    data.Presets[1].Slots["2"].MinWave = 4
    data.Presets[1].Slots["2"].MaxWave = 15
    data.Presets[1].Slots["2"].PlacementZones.StoryMap = {
        { Position = { X = 20, Y = 0, Z = 30 }, Radius = 5 },
        { Position = { X = -20, Y = 0, Z = 30 }, Radius = 5 },
        { Position = { X = 0, Y = 0, Z = -30 }, Radius = 0 }
    }
    data.Presets[1].Slots["3"].AutoAbilities = true
    data.Presets[1].Slots["3"].AutoAbilityStartWave = 15
    local hotbar = { Slots = {} }
    for index, asset in { "Senku", "Inumaki", "Yamamoto" } do
        hotbar.Slots[tostring(index)] = {
            Asset = asset,
            AssetType = "Unit",
            Data = { Asset = asset, Level = 1 }
        }
    end
    return data, hotbar
end

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated story data
    local initialData, initialHotbar = fixture()
    local sharedPresets = {}
    local codesByPreset = {}
    local shareRandom = Random.new(15)
    local sharingUnavailable = false
    local data = scope:Value(initialData)
    local hotbar = scope:Value(initialHotbar)
    local enabled = scope:Value(false)
    local visible = scope:Value(true)
    local status = scope:Value("Isolated preview · all actions update fixtures only")
    local preset = scope:Computed(function(use)
        local current = use(data)
        return current.Presets[current.SelectedPresetIndex]
    end)
    local root = scope:New "Frame" {
        Name = "AutoPlayStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target
    }

    -- Fixture callbacks
    local function dispatch(action: string, ...: any)
        local args = { ... }
        local updated = TableUtils.Copy(peek(data), true)
        local selected = updated.Presets[updated.SelectedPresetIndex]
        if action == "AutoPlay_SetSlot" then
            for key, value in args[2] do
                selected.Slots[tostring(args[1])][key] = value
            end
        elseif action == "AutoPlay_SetSlotZones" then
            selected.Slots[tostring(args[1])].PlacementZones[args[2]] = args[3]
        elseif action == "AutoPlay_SetRanges" then
            selected.NonFarmUnitRange = args[1]
            selected.FarmUnitRange = math.max(args[1], args[2])
        elseif action == "AutoPlay_SelectPreset" then
            updated.SelectedPresetIndex = args[1]
        elseif action == "AutoPlay_CreatePreset" then
            table.insert(updated.Presets, AutoPlayUtils:GetDefaultPreset(#updated.Presets + 1))
            updated.SelectedPresetIndex = #updated.Presets
        elseif action == "AutoPlay_DuplicatePreset" then
            local duplicate = TableUtils.Copy(updated.Presets[args[1]], true)
            duplicate.Name = "Fixture Copy"
            table.insert(updated.Presets, duplicate)
            updated.SelectedPresetIndex = #updated.Presets
        elseif action == "AutoPlay_RenamePreset" then
            updated.Presets[args[1]].Name = args[2]
            updated.Presets[args[1]].DefaultName = false
        elseif action == "AutoPlay_DeletePreset" then
            if #updated.Presets <= 1 then
                return false
            end
            table.remove(updated.Presets, args[1])
            updated.SelectedPresetIndex = math.clamp(updated.SelectedPresetIndex, 1, #updated.Presets)
        elseif action == "AutoPlay_SharePreset" then
            if sharingUnavailable then
                return false, "Sharing is unavailable. Please try again."
            end
            local encoded = assert(Codec:Encode(updated.Presets[args[1]]))
            local code = codesByPreset[encoded]
            if not code then
                code = ShareCode:Generate(shareRandom)
                sharedPresets[code] = encoded
                codesByPreset[encoded] = code
            end
            return true, ShareCode:Format(code)
        elseif action == "AutoPlay_ImportPreset" then
            if #updated.Presets >= AutoPlayUtils.MaxPresets then
                return false, "Preset limit reached."
            end
            local normalized = ShareCode:Normalize(args[1])
            if normalized and not sharedPresets[normalized] then
                return false, "Code not found. Check it and try again."
            end
            local imported, message = Codec:Decode(if normalized then sharedPresets[normalized] else args[1])
            if not imported then
                return false, message
            end
            imported.Name = AutoPlayUtils:GetDefaultPresetName(#updated.Presets + 1)
            table.insert(updated.Presets, imported)
            updated.SelectedPresetIndex = #updated.Presets
        elseif action == "SetAutoPlayEnabled" then
            enabled:set(args[1])
        elseif action == "AutoPlay_SelectSlotZone" then
            local zones = selected.Slots[tostring(args[1])].PlacementZones.StoryMap or {}
            zones[args[2]] = { Position = { X = 40, Y = 0, Z = 40 }, Radius = args[3] }
            selected.Slots[tostring(args[1])].PlacementZones.StoryMap = zones
        end
        data:set(updated)
        status:set(`Preview action: {action}`)
        root:SetAttribute("LastAction", action)
        return true
    end

    local function openSlot(index: number)
        scope:SlotPrompt({
            SlotIndex = index,
            PresetData = preset,
            HotbarData = hotbar,
            MapKey = "StoryMap",
            OnAction = dispatch
        })
    end

    local function control(command: string, argument: any?)
        if command == "Slot" then
            openSlot(argument or 2)
        elseif command == "Share" then
            local presetIndex = peek(data).SelectedPresetIndex
            scope:SharingPrompt({
                Preset = peek(preset),
                OnShare = function()
                    return dispatch("AutoPlay_SharePreset", presetIndex)
                end
            })
        elseif command == "SharingUnavailable" then
            sharingUnavailable = argument == true
        elseif command == "Import" then
            scope:SharingPrompt({
                OnImport = function(code: string)
                    return dispatch("AutoPlay_ImportPreset", code)
                end
            })
        elseif command == "Empty" then
            hotbar:set({ Slots = {} })
            data:set(AutoPlayUtils:GetDefaultData())
        elseif command == "Full" then
            local full = AutoPlayUtils:GetDefaultData()
            for index = 1, AutoPlayUtils.MaxPresets do
                full.Presets[index] = AutoPlayUtils:GetDefaultPreset(index)
                full.Presets[index].Name = `Long Preset Name {index}`
            end
            data:set(full)
        elseif command == "Reset" then
            sharingUnavailable = false
            local fresh, freshHotbar = fixture()
            data:set(fresh)
            hotbar:set(freshHotbar)
            enabled:set(false)
            visible:set(true)
        elseif command == "Reopen" then
            visible:set(true)
        elseif command == "Close" then
            visible:set(false)
        elseif command == "GetData" then
            return TableUtils.Copy(peek(data), true)
        elseif command == "GetCode" then
            return Codec:Encode(peek(preset))
        elseif command == "GetShortCode" then
            local success, code = dispatch("AutoPlay_SharePreset", peek(data).SelectedPresetIndex)
            return if success then code else nil
        end
    end

    scope:New "BindableFunction" {
        Name = "FixtureControl",
        Parent = root,
        OnInvoke = control
    }

    -- Story controls stay separate from the menu.
    scope:Block({
        Size = UDim2.fromOffset(240, 0),
        Position = UDim2.fromOffset(24, 24),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 10),
        Parent = root,

        [Children] = {
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = status,
                TextWrapped = true,
                TextSize = 16,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            }),
            scope:ForPairs(
                { "Reset", "Empty", "Full", "Reopen", "Share", "Import" },
                function(use, scope: typeof(scope), index, command)
                    return index,
                        scope:PrimaryButton({
                            Size = UDim2.new(1, 0, 0, 42),
                            Text = command,
                            TextSize = 18,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = index,

                            [OnEvent("Activated")] = function()
                                control(command)
                            end
                        })
                end
            )
        }
    })

    scope:Hydrate(root) {
        [Children] = scope:Computed(function(use, scope: typeof(scope))
            if not use(visible) then
                return
            end
            return scope:AutoPlaySettings({
                Data = data,
                HotbarData = hotbar,
                Enabled = enabled,
                MapKey = "StoryMap",
                OnAction = dispatch,
                OnClose = function()
                    visible:set(false)
                end
            })
        end)
    }
    return function()
        scope:doCleanup()
    end
end
