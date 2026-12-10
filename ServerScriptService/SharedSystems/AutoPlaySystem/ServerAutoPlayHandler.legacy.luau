local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(ReplicatedStorage.Shared.Utils)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local HotbarClass = require(ServerStorage.Modules.HotbarClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)

local AutoPlayPresetCodec = require(ReplicatedStorage.Shared.Information.AutoPlayPresetCodec)
local AutoPlayShareCode = require(ReplicatedStorage.Shared.Information.AutoPlayShareCode)
local PresetShareStore = require(script.Parent.PresetShareStore)

local INPUT_RATE_LIMIT = 2
local presetShareStore = PresetShareStore.new()

local lastInputTimes = {}
local inputCooldowns = {}
local shareRequests = {}
local importRequests = {}

local function beginPresetRequest(requests: {}, player: Player, cooldown: number): {}?
    local previous = requests[player]
    local now = os.clock()
    if previous and (previous.Pending or now - previous.Time < cooldown) then
        return nil
    end
    local request = { Pending = true, Time = now }
    requests[player] = request
    return request
end

local function setLastInput(player: Player)
    lastInputTimes[player] = os.clock()
end

for _, player in Players:GetPlayers() do
    setLastInput(player)
end

Players.PlayerAdded:Connect(setLastInput)
Players.PlayerRemoving:Connect(function(player: Player)
    lastInputTimes[player] = nil
    inputCooldowns[player] = nil
    shareRequests[player] = nil
    importRequests[player] = nil
end)

local function getPlayerClass(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not AutoPlayUtils:IsPlayerAllowed(player) then
        playerClass:SendWarning("Auto Play is not available!")
        return
    end
    return playerClass
end

local function getAutoPlayData(playerClass)
    local autoPlayData = AutoPlayUtils:NormalizeData(playerClass:Get({ "AutoPlayData" }))
    playerClass:Set({ "AutoPlayData" }, autoPlayData)
    return autoPlayData
end

local function getPreset(playerClass, presetIndex: unknown)
    local autoPlayData = getAutoPlayData(playerClass)
    local presets = autoPlayData.Presets
    local presetIndex = tonumber(presetIndex) or autoPlayData.SelectedPresetIndex

    assert(Utils:VerifyNumber(presetIndex, 1, #presets, true), `Invalid presetIndex {presetIndex}`)
    return autoPlayData, presets[presetIndex], presetIndex
end

local function isDuplicateName(presets: {}, presetIndex: number, name: string): boolean
    local lowerName = string.lower(name)

    for index, preset in presets do
        if index == presetIndex then
            continue
        end

        if string.lower(preset.Name) == lowerName then
            return true
        end
    end
    return false
end

local function getUniqueCopyName(presets: {}, presetIndex: number, name: string): string
    local attempt = 1

    while true do
        local suffix = if attempt == 1 then " (Copy)" else ` (Copy {attempt})`
        local maxBaseLength = AutoPlayUtils.MaxPresetNameLength - #suffix
        local baseName = string.sub(name, 1, math.max(maxBaseLength, 0))
        local copyName = `{baseName}{suffix}`

        if not isDuplicateName(presets, presetIndex, copyName) then
            return copyName
        end

        attempt += 1
    end
end

local function saveAutoPlayData(playerClass, autoPlayData: {})
    autoPlayData = AutoPlayUtils:NormalizeData(autoPlayData)
    playerClass:Set({ "AutoPlayData" }, autoPlayData)
    return autoPlayData
end

Nodes.AUTO_REJOIN_INPUT:Connect(function(player: Player, idleSeconds: unknown)
    local now = os.clock()
    local lastCooldown = inputCooldowns[player]

    if lastCooldown and now - lastCooldown < INPUT_RATE_LIMIT then
        return
    end

    inputCooldowns[player] = now

    local parsedIdle = tonumber(idleSeconds)
    if typeof(parsedIdle) ~= "number" or parsedIdle ~= parsedIdle or parsedIdle < 0 then
        lastInputTimes[player] = now
        return
    end

    parsedIdle = math.min(parsedIdle, 3600)
    local reportedLastInput = now - parsedIdle
    local existing = lastInputTimes[player]

    -- Fresh activity refreshes the stamp; AFK heartbeats only push it earlier.
    if parsedIdle <= INPUT_RATE_LIMIT then
        lastInputTimes[player] = reportedLastInput
    elseif not existing or reportedLastInput < existing then
        lastInputTimes[player] = reportedLastInput
    end
end)

Nodes.AUTO_PLAY_DUPLICATE_PRESET:HandleRequest(function(player: Player, presetIndex: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    local autoPlayData, preset = getPreset(playerClass, presetIndex)
    local presets = autoPlayData.Presets

    if #presets >= AutoPlayUtils.MaxPresets then
        playerClass:SendWarning(`You can only have {AutoPlayUtils.MaxPresets} Auto Play presets!`)
        return false
    end

    local newPresetIndex = #presets + 1
    local duplicatedPreset = TableUtils.Copy(preset, true)
    duplicatedPreset.Name = getUniqueCopyName(presets, newPresetIndex, preset.Name)
    duplicatedPreset.DefaultName = false

    table.insert(presets, AutoPlayUtils:NormalizePreset(duplicatedPreset, newPresetIndex))
    autoPlayData.SelectedPresetIndex = newPresetIndex

    saveAutoPlayData(playerClass, autoPlayData)
    return true, newPresetIndex
end)

Nodes.GET_AUTO_REJOIN_LAST_INPUT:IgnoreClient()
Nodes.GET_AUTO_REJOIN_LAST_INPUT:Connect(function(player: Player)
    return lastInputTimes[player] or os.clock()
end)

Nodes.AUTO_PLAY_CREATE_PRESET:HandleRequest(function(player: Player)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    local autoPlayData = getAutoPlayData(playerClass)
    local presets = autoPlayData.Presets

    if #presets >= AutoPlayUtils.MaxPresets then
        playerClass:SendWarning(`You can only have {AutoPlayUtils.MaxPresets} Auto Play presets!`)
        return false
    end

    local presetIndex = #presets + 1
    table.insert(presets, AutoPlayUtils:GetDefaultPreset(presetIndex))
    autoPlayData.SelectedPresetIndex = presetIndex

    saveAutoPlayData(playerClass, autoPlayData)
    return true, presetIndex
end)

Nodes.AUTO_PLAY_DELETE_PRESET:HandleRequest(function(player: Player, presetIndex: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    local autoPlayData, _, presetIndex = getPreset(playerClass, presetIndex)
    local presets = autoPlayData.Presets

    if #presets <= 1 then
        playerClass:SendWarning("You need at least one Auto Play preset!")
        return false
    end

    table.remove(presets, presetIndex)
    AutoPlayUtils:CompactPresetNames(presets)
    autoPlayData.SelectedPresetIndex = math.clamp(autoPlayData.SelectedPresetIndex, 1, #presets)

    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_RENAME_PRESET:HandleRequest(function(player: Player, presetIndex: unknown, name: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    assert(typeof(name) == "string", `Invalid preset name {name}`)

    local autoPlayData, preset, presetIndex = getPreset(playerClass, presetIndex)
    local presets = autoPlayData.Presets
    name = string.gsub(name, "^%s+", "")
    name = string.gsub(name, "%s+$", "")

    local success, errMessage = pcall(function()
        local filteredResult = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PrivateChat)
        name = filteredResult:GetNonChatStringForUserAsync(player.UserId)
    end)

    if not success then
        playerClass:SendWarning(errMessage)
        return false
    end
    if #name == 0 then
        playerClass:SendWarning("Preset name cannot be empty!")
        return false
    end
    if #name > AutoPlayUtils.MaxPresetNameLength then
        playerClass:SendWarning(`Preset names cannot be longer than {AutoPlayUtils.MaxPresetNameLength} characters!`)
        return false
    end
    if isDuplicateName(presets, presetIndex, name) then
        playerClass:SendWarning("You already have an Auto Play preset with that name!")
        return false
    end

    preset.Name = name
    preset.DefaultName = name == AutoPlayUtils:GetDefaultPresetName(presetIndex)

    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SELECT_PRESET:HandleRequest(function(player: Player, presetIndex: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    local autoPlayData = getAutoPlayData(playerClass)
    presetIndex = tonumber(presetIndex)
    assert(Utils:VerifyNumber(presetIndex, 1, #autoPlayData.Presets, true), `Invalid presetIndex {presetIndex}`)

    autoPlayData.SelectedPresetIndex = presetIndex
    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SET_RANGES:HandleRequest(function(
    player: Player,
    presetIndex: unknown,
    nonFarmUnitRange: unknown,
    farmUnitRange: unknown
)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    nonFarmUnitRange = tonumber(nonFarmUnitRange)
    farmUnitRange = tonumber(farmUnitRange)

    assert(
        Utils:VerifyNumber(nonFarmUnitRange, 0, AutoPlayUtils.MaxRange),
        `Invalid nonFarmUnitRange {nonFarmUnitRange}`
    )
    assert(Utils:VerifyNumber(farmUnitRange, 0, AutoPlayUtils.MaxRange), `Invalid farmUnitRange {farmUnitRange}`)
    farmUnitRange = math.max(nonFarmUnitRange, farmUnitRange)

    local autoPlayData, preset = getPreset(playerClass, presetIndex)
    preset.NonFarmUnitRange = nonFarmUnitRange
    preset.FarmUnitRange = farmUnitRange

    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SET_UPGRADE_MODE:HandleRequest(function(player: Player, presetIndex: unknown, upgradeMode: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    assert(
        typeof(upgradeMode) == "string" and AutoPlayUtils.UpgradeModes[upgradeMode],
        `Invalid upgradeMode {upgradeMode}`
    )

    local autoPlayData, preset = getPreset(playerClass, presetIndex)
    preset.UpgradeMode = upgradeMode

    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SET_SLOT:HandleRequest(function(
    player: Player,
    presetIndex: unknown,
    slotIndex: unknown,
    slotData: unknown
)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    assert(HotbarClass.IsSlotIndexValid(slotIndex), `Invalid slotIndex {slotIndex}`)
    slotIndex = tonumber(slotIndex)
    assert(Utils:VerifyNumber(slotIndex, 1, AutoPlayUtils.MaxSlots, true), `Invalid slotIndex {slotIndex}`)
    assert(typeof(slotData) == "table", `Invalid slotData {slotData}`)

    local autoPlayData, preset = getPreset(playerClass, presetIndex)
    local slotIndex = tostring(slotIndex)
    local slot = TableUtils.Copy(preset.Slots[slotIndex] or AutoPlayUtils:GetDefaultSlot(tonumber(slotIndex)), true)

    if slotData.Enabled ~= nil then
        assert(typeof(slotData.Enabled) == "boolean", `Invalid Enabled {slotData.Enabled}`)
        slot.Enabled = slotData.Enabled
    end
    if slotData.AutoUpgrade ~= nil then
        assert(typeof(slotData.AutoUpgrade) == "boolean", `Invalid AutoUpgrade {slotData.AutoUpgrade}`)
        slot.AutoUpgrade = slotData.AutoUpgrade
    end
    if slotData.AutoAbilities ~= nil then
        assert(typeof(slotData.AutoAbilities) == "boolean", `Invalid AutoAbilities {slotData.AutoAbilities}`)
        slot.AutoAbilities = slotData.AutoAbilities
    end
    if slotData.AutoUpgradePriority ~= nil then
        local autoUpgradePriority = slotData.AutoUpgradePriority
        assert(
            Utils:VerifyNumber(autoUpgradePriority, 1, AutoPlayUtils.MaxAutoUpgradePriority, true),
            `Invalid AutoUpgradePriority {autoUpgradePriority}`
        )
        slot.AutoUpgradePriority = autoUpgradePriority
    end
    if slotData.MinWave ~= nil then
        if slotData.MinWave == -1 then
            slot.MinWave = nil
        else
            assert(
                Utils:VerifyNumber(slotData.MinWave, 0, AutoPlayUtils.MaxWave, true),
                `Invalid MinWave {slotData.MinWave}`
            )
            slot.MinWave = slotData.MinWave
        end
    end
    if slotData.MaxWave ~= nil then
        if slotData.MaxWave == -1 then
            slot.MaxWave = nil
        else
            assert(
                Utils:VerifyNumber(slotData.MaxWave, 1, AutoPlayUtils.MaxWave, true),
                `Invalid MaxWave {slotData.MaxWave}`
            )
            slot.MaxWave = slotData.MaxWave
        end
    end
    if slotData.AutoAbilityStartWave ~= nil then
        if slotData.AutoAbilityStartWave == -1 then
            slot.AutoAbilityStartWave = nil
        else
            assert(
                Utils:VerifyNumber(slotData.AutoAbilityStartWave, 1, AutoPlayUtils.MaxWave, true),
                `Invalid AutoAbilityStartWave {slotData.AutoAbilityStartWave}`
            )
            slot.AutoAbilityStartWave = slotData.AutoAbilityStartWave
        end
    end
    if slotData.PlacementLimit ~= nil then
        if slotData.PlacementLimit == -1 then
            slot.PlacementLimit = nil
        else
            assert(
                Utils:VerifyNumber(slotData.PlacementLimit, 1, math.huge, true),
                `Invalid PlacementLimit {slotData.PlacementLimit}`
            )
            slot.PlacementLimit = slotData.PlacementLimit
        end
    end
    if slotData.MaxUpgrade ~= nil then
        if slotData.MaxUpgrade == -1 then
            slot.MaxUpgrade = nil
        else
            assert(
                Utils:VerifyNumber(slotData.MaxUpgrade, 1, math.huge, true),
                `Invalid MaxUpgrade {slotData.MaxUpgrade}`
            )
            slot.MaxUpgrade = slotData.MaxUpgrade
        end
    end
    if slotData.Targeting ~= nil then
        assert(
            typeof(slotData.Targeting) == "string" and table.find(UnitUtils.TargetPriorities, slotData.Targeting),
            `Invalid Targeting {slotData.Targeting}`
        )
        slot.Targeting = slotData.Targeting
    end

    if slot.MinWave and slot.MinWave > 0 and slot.MaxWave and slot.MaxWave > 0 and slot.MinWave > slot.MaxWave then
        playerClass:SendWarning("Minimum wave cannot be greater than maximum wave.")
        return false
    end

    preset.Slots[slotIndex] = slot
    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SET_ANCHOR:HandleRequest(function(
    player: Player,
    presetIndex: unknown,
    mapKey: unknown,
    anchorData: unknown
)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    assert(typeof(mapKey) == "string", `Invalid mapKey {mapKey}`)

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    local mapClass = currentGame and currentGame.MapClass
    local currentMapKey = mapClass and AutoPlayUtils:GetMapKey(mapClass:GetParameters(), mapClass:GetSpawnPartName())

    if mapClass then
        assert(currentMapKey == mapKey, `Invalid mapKey {mapKey}`)
    end

    if typeof(anchorData) == "CFrame" then
        assert(mapClass, "CFrame anchors can only be used for the current map")
        anchorData = AutoPlayUtils:GetAnchorFromCFrame(anchorData)
    end

    assert(typeof(anchorData) == "table", `Invalid anchorData {anchorData}`)

    if anchorData.Position ~= nil then
        assert(AutoPlayUtils:IsPositionAnchor(anchorData), "Invalid anchor position")
    end
    local normalizedAnchor = AutoPlayUtils:NormalizeAnchor(anchorData)
    if normalizedAnchor.Position then
        local autoPlayData, preset = getPreset(playerClass, presetIndex)
        preset.MapAnchors[mapKey] = normalizedAnchor
        saveAutoPlayData(playerClass, autoPlayData)
        return true
    end

    assert(
        typeof(anchorData.PathIndex) == "number" or typeof(anchorData.PathIndex) == "string",
        `Invalid PathIndex {anchorData.PathIndex}`
    )

    local waypointIndex = tonumber(anchorData.WaypointIndex)
    local pathProgress = tonumber(anchorData.PathProgress)

    if anchorData.PathProgressRatio ~= nil then
        assert(mapClass and currentMapKey == mapKey, "PathProgressRatio can only be used for the current map")
        local pathProgressRatio = tonumber(anchorData.PathProgressRatio)
        assert(
            Utils:VerifyNumber(pathProgressRatio, 0, 0.999),
            `Invalid PathProgressRatio {anchorData.PathProgressRatio}`
        )

        waypointIndex, pathProgress = mapClass:GetWaypointFromRatio(anchorData.PathIndex, pathProgressRatio)
    end

    assert(Utils:VerifyNumber(waypointIndex, 1, math.huge, true), `Invalid WaypointIndex {waypointIndex}`)
    assert(Utils:VerifyNumber(pathProgress, 0, 0.999), `Invalid PathProgress {pathProgress}`)

    if mapClass and currentMapKey == mapKey then
        local path = mapClass:GetPath(anchorData.PathIndex)
        assert(path, `Invalid PathIndex {anchorData.PathIndex}`)
        assert(waypointIndex <= math.max(#path - 1, 1), `Invalid WaypointIndex {waypointIndex}`)
    end

    local autoPlayData, preset = getPreset(playerClass, presetIndex)
    preset.MapAnchors[mapKey] = {
        PathIndex = anchorData.PathIndex,
        WaypointIndex = waypointIndex,
        PathProgress = pathProgress
    }

    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SET_SLOT_ZONES:HandleRequest(function(
    player: Player,
    presetIndex: unknown,
    mapKey: unknown,
    slotIndex: unknown,
    zones: unknown
)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    assert(Utils:VerifyNumber(slotIndex, 1, AutoPlayUtils.MaxSlots, true), "Invalid slot")
    assert(typeof(mapKey) == "string" and #mapKey <= 100, "Invalid map")
    assert(typeof(zones) == "table" and #zones <= AutoPlayUtils.MaxPlacementZones, "Invalid zones")

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    local mapClass = currentGame and currentGame.MapClass
    local currentMapKey = mapClass and AutoPlayUtils:GetMapKey(mapClass:GetParameters(), mapClass:GetSpawnPartName())
    assert(mapClass and currentMapKey == mapKey, "Zones can only be edited for the current map")

    local count = 0
    for index, zone in zones do
        count += 1
        assert(Utils:VerifyNumber(index, 1, #zones, true), "Invalid zone index")
        assert(AutoPlayUtils:IsPositionAnchor(zone), "Invalid zone position")
        assert(Utils:VerifyNumber(zone.Radius, 0, AutoPlayUtils.MaxRange), "Invalid zone radius")
    end
    assert(count == #zones, "Invalid zone list")

    local autoPlayData, preset = getPreset(playerClass, presetIndex)
    local slot = preset.Slots[tostring(slotIndex)]
    slot.PlacementZones[mapKey] = if #zones > 0 then AutoPlayUtils:NormalizeZones(zones) else nil
    saveAutoPlayData(playerClass, autoPlayData)
    return true
end)

Nodes.AUTO_PLAY_SHARE_PRESET:HandleRequest(function(player: Player, presetIndex: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end
    local data = getAutoPlayData(playerClass)
    if not Utils:VerifyNumber(presetIndex, 1, #data.Presets, true) then
        return false, "Choose a preset to share."
    end
    local request = beginPresetRequest(shareRequests, player, 10)
    if not request then
        return false, "Please wait a moment and try again."
    end

    -- Only the server's saved preset can be published.
    local ok, code, message = pcall(presetShareStore.Publish, presetShareStore, data.Presets[presetIndex])
    request.Pending = false
    if PlayerClasses[player] ~= playerClass then
        return false
    end
    if not ok or not code then
        return false, if ok then message else "Sharing is unavailable. Please try again."
    end
    return true, code
end)

Nodes.AUTO_PLAY_IMPORT_PRESET:HandleRequest(function(player: Player, payload: unknown)
    local playerClass = getPlayerClass(player)
    if not playerClass then
        return false
    end

    local imported
    if typeof(payload) == "string" then
        local code, message = AutoPlayShareCode:Normalize(payload)
        if not code then
            return false, message
        end
        local request = beginPresetRequest(importRequests, player, 2)
        if not request then
            return false, "Please wait a moment and try again."
        end
        local ok, preset, detail = pcall(presetShareStore.Resolve, presetShareStore, code)
        request.Pending = false
        if PlayerClasses[player] ~= playerClass then
            return false
        end
        if not ok or not preset then
            return false, if ok then detail else "Import is unavailable. Please try again."
        end
        -- The client waits 20 seconds; a slower lookup must not import after it times
        -- out.
        if os.clock() - request.Time >= 18 then
            return false, "Import took too long. Please try again."
        end
        imported = preset
    end

    -- Fetch again after the lookup yields so concurrent edits and preset limits survive.
    local autoPlayData = getAutoPlayData(playerClass)
    if #autoPlayData.Presets >= AutoPlayUtils.MaxPresets then
        local message = `You can only have {AutoPlayUtils.MaxPresets} Auto Play presets!`
        playerClass:SendWarning(message)
        return false, message
    end

    local presetIndex = #autoPlayData.Presets + 1
    -- Existing clients can still send a versioned payload instead of a lookup code.
    local preset, message
    if imported then
        preset = AutoPlayUtils:NormalizePreset(imported, presetIndex)
        preset.Name = AutoPlayUtils:GetDefaultPresetName(presetIndex)
        preset.DefaultName = true
    else
        preset, message = AutoPlayPresetCodec:FromPayload(payload, presetIndex)
    end
    if not preset then
        playerClass:SendWarning(message)
        return false, message
    end

    table.insert(autoPlayData.Presets, preset)
    autoPlayData.SelectedPresetIndex = presetIndex
    saveAutoPlayData(playerClass, autoPlayData)
    return true, presetIndex
end)
