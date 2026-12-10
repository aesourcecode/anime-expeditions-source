local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Nodes = require(ReplicatedStorage.Nodes)
local TableUtil = require(script.TableUtil)

-- How to get dump
-- 1. Set SAVE_DUMP to true
-- 2. Set SYNCING_ENABLED to true
-- 3. Start playtest
-- 4. Wait for 1st sync
-- 5. When 1st sync happened, find SheetDumps folder in ServerStorage
-- 6. Copy it, stop playtest and paste it under LiveSheetSyncHandler.CachedSheetData
-- 7. Remove or rename previous dump

local SAVE_DUMP = false
local SYNCING_ENABLED = game.GameId == 10044309547 -- don't sync at all, uses cached data only
local SPREADSHEET_ID = "1KahkeDneSZ5swQXoqheCKMz1KrbSiFiGX1Gl0paVkKw"
local START_TIME = tick()

local lastModDataCache = {}
local syncedData, filteredData = {}, {}
local cachedSheetData = require(script.CachedSheetData)
local hasDumped = false

local module = {}

function module:TypeTransform(strInput: string)
    if typeof(strInput) == "boolean" then
        return strInput
    end

    local lowerStrInput = string.lower(strInput)

    if string.match(lowerStrInput, "^string%(") then
        return string.sub(strInput, 8, #strInput - 1)
    end

    if lowerStrInput == "true" then
        return true
    end
    if lowerStrInput == "false" then
        return false
    end

    if #string.split(strInput, ", ") > 1 then
        return string.split(strInput, ", ")
    end
    if #string.split(strInput, ",") > 1 then
        return string.split(strInput, ",")
    end

    local n = tonumber(strInput)
    if tostring(n) == strInput then
        return n -- number
    end
    return strInput
end

function module:GetCachedSheet(moduleScript: ModuleScript): string?
    local sheetId = moduleScript:GetAttribute("SheetId")
    assert(sheetId, "Does not have SheetId for " .. moduleScript.Name)

    return cachedSheetData[sheetId]
end

function module:DownloadSheet(module: ModuleScript): string?
    local sheetId = module:GetAttribute("SheetId")
    assert(sheetId, "Does not have SheetId for " .. module.Name)

    -- Fetch new data
    local response = HttpService:RequestAsync({
        Url = string.format(
            "https://docs.google.com/spreadsheets/d/%s/gviz/tq?tqx=out:json&headers=1&gid=%s",
            SPREADSHEET_ID,
            sheetId
        ),
        Method = "GET",
        Headers = {}
    })

    if response.Success == true then
        local resultJSON = string.match(response.Body, "{.+}")
        return resultJSON -- return json data
    else
        error(response)
    end
end

function module:SheetToTable(jData: string)
    local sheetData = HttpService:JSONDecode(jData)
    local dataCache = {}
    local sTbl = sheetData.table

    for index, row in sTbl.rows do
        local data = {}
        for column = 1, #row.c do
            local columnName = sTbl.cols[column].label
            columnName = string.gsub(columnName, "^%s*(.-)%s*$", "%1")
            if columnName == "" then
                continue
            end
            local columnData = row.c[column]
            if columnData ~= nil and columnData.v ~= nil then
                local val = module:TypeTransform(columnData.v)
                if typeof(val) == "string" then
                    val = string.gsub(val, "^%s*(.-)%s*$", "%1")
                end
                data[columnName] = val
            end
        end
        dataCache[index] = data
    end
    return dataCache, sheetData.table
end

-- Returns a filtered copy of the passed input data that excludes all entries with future
-- update versions.
function module:FilterReplicatedData<T>(key: string?, input: T): T?
    if type(input) ~= "table" then
        return input
    end

    -- If entry has update value, immediately return nil
    local Information = require(ReplicatedStorage.Shared.Information)
    local assetInfo = Information.Assets[key] or {}
    local assetUpdate = tonumber(assetInfo.Update or 0)
    local inputUpdate = tonumber(input.Update or 0)
    local maxUpdate = math.max(assetUpdate, inputUpdate)
    if maxUpdate > Information.Update then
        return
    end

    -- Hide Chances
    local toCheck = { assetInfo, input }
    for _, source in toCheck do
        if not source.ChancesHidden then
            continue
        end

        local toRemove = { "Rewards", "Chances" }
        local modifiedSource = table.clone(source)

        for _, key in toRemove do
            local sourceEntries = modifiedSource[key]
            if not sourceEntries then
                continue
            end

            local modifiedEntries = TableUtil.Copy(sourceEntries, true)
            for _, rewardEntry in modifiedEntries do
                if rewardEntry.Chance then
                    rewardEntry.Chance = nil
                end
            end
            modifiedSource[key] = modifiedEntries
        end
    end

    -- If not, check for nested update values and recursively filter them out
    input = table.clone(input)
    for key, value in input do
        input[key] = module:FilterReplicatedData(key, value)
    end
    return input
end

function module:FireSyncedChanges(moduleScript: ModuleScript)
    local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
    local parsedData, filteredData = syncedData[moduleScript], filteredData[moduleScript]

    Nodes.LIVE_SYNC_CHANGES:FireSelf(moduleScript.Name)

    for player, playerClass in PlayerClasses do
        local allowedData = if playerClass:IsTrusted() or playerClass:IsWikiTrusted() then parsedData else filteredData
        Nodes.LIVE_SYNC_CHANGES:FireClient(player, moduleScript, allowedData)
    end
end

function module:SyncModuleScript(moduleScript: ModuleScript, sheetData: {})
    if lastModDataCache[moduleScript] == sheetData then
        return
    end
    lastModDataCache[moduleScript] = sheetData

    local parsedData, rawData = module:SheetToTable(sheetData)
    local parserModule = moduleScript:FindFirstChild("Parser")
    if parserModule then
        local clone = parserModule:Clone()
        game.Debris:AddItem(clone, 1)
        parsedData = require(clone)(parsedData, rawData) or parsedData
        clone:Destroy()
    end

    local writerModule = moduleScript:FindFirstChild("Writer")
    local changesMade = false

    if writerModule then
        local success, result = pcall(require, writerModule)
        if success then
            local changed = result(parsedData)
            if changed then
                changesMade = true
            end
        else
            warn(result)
        end
    else
        warn(`No writer found for module {moduleScript.Name}`)
    end

    if changesMade then
        syncedData[moduleScript] = parsedData
        filteredData[moduleScript] = module:FilterReplicatedData(nil, parsedData)
        module:FireSyncedChanges(moduleScript)
    end
end

function module:InitializeModuleScript(moduleScript: ModuleScript)
    local cachedData = module:GetCachedSheet(moduleScript)
    if not cachedData then
        return
    end

    module:SyncModuleScript(moduleScript, cachedData)
end

function module:UpdateModuleScript(moduleScript: ModuleScript)
    local newData = module:DownloadSheet(moduleScript)
    if not newData then
        return
    end

    local sheetId = moduleScript:GetAttribute("SheetId")
    cachedSheetData[sheetId] = newData
    module:SyncModuleScript(moduleScript, newData)
end

local function splitByLength(str: string, length: number)
    local result = {}
    local totalLength = #str

    for i = 1, totalLength, length do
        local chunk = string.sub(str, i, i + length - 1)
        result[#result + 1] = chunk
    end

    return result
end

function module:DumpData(isCommand: boolean?)
    local parent = if isCommand
        then game.ServerScriptService.SharedSystems.SheetSyncSystem.SheetSync.CachedSheetData
        else ServerStorage
    local oldDump = parent:FindFirstChild("SheetDumps")
    local dumpFolder = Instance.new("Folder", parent)
    dumpFolder.Name = "SheetDumps"

    local timeNow = DateTime.now():ToUniversalTime()
    dumpFolder:SetAttribute("TimeSaved", `Day: {timeNow.Day}, Hour: {timeNow.Hour}, Minute: {timeNow.Minute}`)
    print("saving in process... please wait...")

    if isCommand then
        local selectedModules = CollectionService:GetTagged("GoogleSheetLiveSync")

        for _, syncModule: ModuleScript in selectedModules do
            local newData = module:DownloadSheet(syncModule)
            if not newData then
                continue
            end

            local sheetId = syncModule:GetAttribute("SheetId")
            cachedSheetData[sheetId] = newData
        end
    end

    for sheetId, sheetData in cachedSheetData do
        local chunks = splitByLength(sheetData, 100_000)

        for index, chunk in ipairs(chunks) do
            local newValue = Instance.new("StringValue")
            newValue.Name = sheetId .. "_" .. index
            newValue.Value = chunk
            newValue.Parent = dumpFolder
        end
    end

    if oldDump then
        oldDump:Destroy()
    end

    print("DONE!")
end

function module:Init()
    local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
    local selectedModules = CollectionService:GetTagged("GoogleSheetLiveSync")
    local priority = { "Assets" }

    for _, requirePriority in { true, false } do
        for _, syncModule: ModuleScript in selectedModules do
            if not syncModule:IsA("ModuleScript") then
                continue
            end
            if not syncModule:HasTag("GoogleSheetLiveSync") then
                continue
            end

            local isPriority = table.find(priority, syncModule.Name) ~= nil
            if isPriority ~= requirePriority then
                continue
            end

            local success, result = pcall(module.InitializeModuleScript, module, syncModule)
            if not success then
                print(syncModule)
                warn(`ISSUE INITIALIZING DATA FOR {syncModule.Name} ERROR:`, { result })
                warn(debug.traceback())
                continue
            end
        end
    end
    workspace:SetAttribute("SheetCacheLoaded", true)

    Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass: PlayerClasses.Class)
        local allowedData = if playerClass:IsTrusted() or playerClass:IsWikiTrusted() then syncedData else filteredData
        for moduleScript, data in allowedData do
            Nodes.LIVE_SYNC_CHANGES:FireClient(player, moduleScript, data)
        end
        Nodes.LIVE_SYNC_COMPLETED:FireClient(player)
    end)

    if SYNCING_ENABLED then
        while true do
            for _, syncModule: ModuleScript in selectedModules do
                if not syncModule:IsA("ModuleScript") then
                    continue
                end
                if not syncModule:HasTag("GoogleSheetLiveSync") then
                    continue
                end

                local success, result = pcall(module.UpdateModuleScript, module, syncModule)
                if not success then
                    print(syncModule)
                    warn(`ISSUE SYNCING DATA FOR {syncModule.Name} ERROR:`, { result })
                    continue
                end
            end
            if not hasDumped and SAVE_DUMP then
                hasDumped = true
                module:DumpData()
            end

            if not workspace:GetAttribute("1stSynced") then
                warn("1st SYNCED", tick() - START_TIME)
                Nodes.CLIENT_MESSAGE:FireAllClients("Data Synced!", 5)
                workspace:SetAttribute("1stSynced", true)
            end

            Nodes.SERVER_LIVE_SYNCED:IgnoreClient()
            Nodes.SERVER_LIVE_SYNCED:FireSelf()
            task.wait(60)
        end
    else
        workspace:SetAttribute("1stSynced", true)
    end
end

return module
