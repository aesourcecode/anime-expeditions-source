local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = Shared:WaitForChild("Information")
local AutoPlayUtils = require(Information:WaitForChild("AutoPlayUtils"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage.Colors)
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local SharedStates = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    GameMapProcessor = require(FusionPackage.Components.Processors.GameMap),
    FreePlacement = require(FusionPackage.Components.Game.FreePlacement),
    RangeIndicator = require(FusionPackage.Components.Game.RangeIndicator)
}

local scope = scoped(Fusion, State, Components)
local selectionScope: typeof(scope)

local selectingAnchor = scope:Value(false)
local selectedCFrame = scope:Value()
local selectedSlot = scope:Value()
local selectedRadius = scope:Value(AutoPlayUtils.DefaultZoneRadius)
local gameMapStates = scope:GameMapProcessor({})
local isAutoPlayEnabled = scope:IsEqual(scope:KeyOf(Dependencies.GamePlayerState, "AutoPlayEnabled"), true)
local autoPlayData = scope:KeyOf(Dependencies.PlayerData, "AutoPlayData")
local mapModel = scope:KeyOf(Dependencies.MapState, "Map")
local spawnPartName = scope:KeyOf(Dependencies.MapState, "SpawnPartName")

local function getSelectedPresetInfo(data: {})
    if typeof(data) ~= "table" then
        return 1, AutoPlayUtils:GetDefaultPreset(1)
    end

    local presets = data.Presets
    local presetIndex = tonumber(data.SelectedPresetIndex) or 1

    if typeof(presets) ~= "table" then
        return 1, AutoPlayUtils:GetDefaultPreset(1)
    end

    presetIndex = math.clamp(math.floor(presetIndex), 1, math.max(#presets, 1))
    return presetIndex, presets[presetIndex] or AutoPlayUtils:GetDefaultPreset(presetIndex)
end

local function getPresetRange(preset: {}, key: string, defaultValue: number): number
    local range = if typeof(preset) == "table" then tonumber(preset[key]) else nil
    return math.clamp(range or defaultValue, 0, AutoPlayUtils.MaxRange)
end

local selectedPreset = scope:Computed(function(use)
    local _, preset = getSelectedPresetInfo(use(autoPlayData))
    return preset
end)

local nonFarmUnitRange = scope:Computed(function(use)
    local preset = use(selectedPreset)
    return getPresetRange(preset, "NonFarmUnitRange", AutoPlayUtils.DefaultNonFarmUnitRange)
end)

local farmUnitRange = scope:Computed(function(use)
    local preset = use(selectedPreset)
    local nonFarmUnitRange = use(nonFarmUnitRange)
    local farmUnitRange = getPresetRange(preset, "FarmUnitRange", AutoPlayUtils.DefaultFarmUnitRange)
    return math.clamp(farmUnitRange, nonFarmUnitRange, AutoPlayUtils.MaxRange)
end)

local currentMapKey = scope:Computed(function(use)
    return AutoPlayUtils:GetMapKey(use(gameMapStates.Parameters), use(spawnPartName))
end)

local savedCFrame = scope:Computed(function(use)
    local preset = use(selectedPreset)
    local mapKey = use(currentMapKey)
    local paths = use(gameMapStates.Paths)
    local map = use(mapModel)
    local parameters = use(gameMapStates.Parameters)
    if not mapKey then
        return
    end

    local anchor = AutoPlayUtils:GetMapAnchor(preset, mapKey, parameters)
    return AutoPlayUtils:GetAnchorCFrameFromPaths(paths, anchor, map)
end)

local displayCFrame = scope:Computed(function(use)
    if use(selectingAnchor) and use(selectedCFrame) then
        return use(selectedCFrame)
    end
    return use(savedCFrame)
end)

local isDisplayCFrameValid = scope:IsValid(displayCFrame)
local isIndicatorVisible = scope:Computed(function(use)
    return use(SharedStates.IsInGame) and use(isDisplayCFrameValid) and (use(isAutoPlayEnabled) or use(selectingAnchor))
end)

local function getDisplayCFrame(cframe: CFrame?): CFrame
    if cframe then
        return CFrame.new(cframe.Position)
    end
    return CFrame.identity
end

local function makeIndicatorModel(scope: Fusion.Scope, cframe: any?, name: string?): Model
    local part = scope:New "Part" {
        Name = "AutoPlayRangeIndicatorPart",
        Size = Vector3.new(0.1, 0.1, 0.1),
        CFrame = scope:Output(getDisplayCFrame, cframe or displayCFrame),
        Transparency = 1,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        Anchored = true
    }
    local model = scope:New "Model" {
        Name = name or "AutoPlayRangeIndicator",
        PrimaryPart = part,

        [Children] = part
    }
    model:SetAttribute("BoundingBoxSize", Vector3.zero)
    return model
end

scope:New "Folder" {
    Name = "AutoPlaySharedArea",
    Parent = workspace,
    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(isIndicatorVisible) then
            return
        end

        local indicatorModel = makeIndicatorModel(scope)

        scope:RangeIndicator({
            Range = scope:Computed(function(use)
                return if use(selectedSlot) then use(selectedRadius) else use(nonFarmUnitRange)
            end),
            Color = Colors.RangeStat,
            Parent = indicatorModel
        })
        if not use(selectedSlot) then
            scope:RangeIndicator({
                Range = farmUnitRange,
                Color = Colors.IndicatorPurple,
                Parent = indicatorModel
            })
        end

        return indicatorModel
    end)
}

-- Saved slot zones use the same world indicator component as the shared area.
scope:New "Folder" {
    Name = "AutoPlaySlotZones",
    Parent = workspace,
    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(SharedStates.IsInGame) or not (use(isAutoPlayEnabled) or use(selectingAnchor)) then
            return
        end
        local mapKey = use(currentMapKey)
        local map = use(mapModel)
        local preset = use(selectedPreset)
        local models = {}
        for slotIndex = 1, AutoPlayUtils.MaxSlots do
            local slot = preset.Slots and preset.Slots[tostring(slotIndex)]
            for zoneIndex, zone in AutoPlayUtils:GetSlotZones(slot, mapKey) do
                local cframe = AutoPlayUtils:GetAnchorCFrameFromPosition(zone, map)
                local model = makeIndicatorModel(scope, cframe, `AutoPlaySlot{slotIndex}Zone{zoneIndex}`)
                scope:RangeIndicator({
                    Range = math.max(zone.Radius, 0.5),
                    Color = Color3.fromHSV((slotIndex - 1) / AutoPlayUtils.MaxSlots, 0.7, 1),
                    Parent = model
                })
                table.insert(models, model)
            end
        end
        return models
    end)
}

local function endPositionSelection(reopen: boolean?)
    if selectionScope then
        selectionScope:doCleanup()
        selectionScope = nil
    end

    selectingAnchor:set(false)
    selectedCFrame:set(nil)
    selectedSlot:set(nil)
    if reopen and peek(SharedStates.IsInGame) then
        Actions.ToggleMenu("AutoPlaySettings", true)
    end
end

local function startPositionSelection(slotIndex: number?, zoneIndex: number?, radius: number?)
    endPositionSelection()
    if not peek(SharedStates.IsInGame) then
        return
    end

    local mapKey = peek(currentMapKey)
    if not mapKey then
        return
    end
    local presetIndex = getSelectedPresetInfo(peek(autoPlayData))
    local saving = false

    SharedStates.SelectedHotbarIndex:set(nil)
    Actions.SelectInstance(nil)
    Actions.ToggleMenu("AutoPlaySettings", false)

    selectionScope = scoped(Fusion, State, Components)
    local activeScope = selectionScope
    selectingAnchor:set(true)
    selectedSlot:set(slotIndex)
    selectedRadius:set(radius or AutoPlayUtils.DefaultZoneRadius)

    local placementModel = selectionScope:FreePlacement({
        Text = if slotIndex then `Select Slot {slotIndex} · Zone {zoneIndex}` else "Select Auto Play Position",
        RestrictRange = false,

        OnPlace = function(cframe: CFrame)
            if saving or activeScope ~= selectionScope then
                return
            end
            if peek(currentMapKey) ~= mapKey then
                endPositionSelection(true)
                return
            end
            saving = true

            local requestSignal
            if slotIndex then
                local data = peek(autoPlayData)
                local preset = data and data.Presets and data.Presets[presetIndex]
                local slot = preset and preset.Slots and preset.Slots[tostring(slotIndex)]
                local zones = AutoPlayUtils:GetSlotZones(slot, mapKey)
                if
                    not preset
                    or not zoneIndex
                    or zoneIndex > #zones + 1
                    or zoneIndex > AutoPlayUtils.MaxPlacementZones
                then
                    endPositionSelection(true)
                    return
                end

                local zone = AutoPlayUtils:GetAnchorFromCFrame(cframe)
                zone.Radius = radius or AutoPlayUtils.DefaultZoneRadius
                zones[zoneIndex] = zone
                requestSignal = Nodes.AUTO_PLAY_SET_SLOT_ZONES:Request(presetIndex, mapKey, slotIndex, zones)
            else
                requestSignal = Nodes.AUTO_PLAY_SET_ANCHOR:Request(presetIndex, mapKey, cframe)
            end
            requestSignal:Timeout(5)
            local success = requestSignal:Wait()
            if activeScope == selectionScope then
                endPositionSelection(true)
                if not success then
                    Actions.SendWarning("The Auto Play position was not saved. Please try again.")
                end
            end
        end,

        OnCancel = function()
            if not saving then
                endPositionSelection(true)
            end
        end
    })
    local placementCFrame = selectionScope:PropertyOf(placementModel, "CFrame")
    selectionScope:Observer(placementCFrame):onBind(function()
        selectedCFrame:set(peek(placementCFrame))
    end)
end

scope:BindAction("StartAutoPlayPositionSelection", startPositionSelection)
scope:Observer(SharedStates.IsInGame):onChange(function()
    if not peek(SharedStates.IsInGame) then
        endPositionSelection()
    end
end)
scope:Observer(currentMapKey):onChange(function()
    endPositionSelection()
end)
