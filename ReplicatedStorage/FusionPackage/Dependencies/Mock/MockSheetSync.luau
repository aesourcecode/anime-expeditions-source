local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local TableUtil = require(ServerScriptService.SharedSystems.SheetSyncSystem.SheetSync.TableUtil)
local Information = require(ReplicatedStorage.Shared.Information)

-- How to get dump
-- 1. Set SAVE_DUMP to true
-- 2. Set SYNCING_DISABLED to false
-- 3. Start playtest
-- 4. Wait for 1st sync
-- 5. When 1st sync happened, find SheetDumps folder in workspace
-- 6. Copy it, stop playtest and paste it in
--    LiveSheetSyncHandler.CachedSheetData.SheetDumps

local cachedSheetData = require(ServerScriptService.SharedSystems.SheetSyncSystem.SheetSync.CachedSheetData)
local lastModDataCache = {}
local syncedData = {}

local function typeTransform(strInput: string)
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

local function getCachedSheet(moduleScript: ModuleScript): string?
    local sheetId = moduleScript:GetAttribute("SheetId")
    assert(sheetId, "Does not have SheetId for " .. moduleScript.Name)

    return cachedSheetData[sheetId]
end

local function downloadSheet(module: ModuleScript): string?
    local spreadsheetId = module:GetAttribute("SpreadsheetId")
    local sheetId = module:GetAttribute("SheetId")
    assert(spreadsheetId, "Does not have SpreadsheetId for " .. module.Name)
    assert(sheetId, "Does not have SheetId for " .. module.Name)

    -- Fetch new data
    local response = HttpService:RequestAsync({
        Url = string.format(
            "https://docs.google.com/spreadsheets/d/%s/gviz/tq?tqx=out:json&headers=1&gid=%s",
            spreadsheetId,
            sheetId
        ),
        Method = "GET",
        Headers = {}
    })

    if response.Success == true then
        local resultJSON = string.match(response.Body, "{.+}")
        cachedSheetData[sheetId] = resultJSON
        return resultJSON -- return json data
    else
        error(response)
    end
end

local function sheetToTable(jData: string)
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
            if columnData ~= nil and columnData.v then
                local val = typeTransform(columnData.v)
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
local function filterFutureUpdateData<T>(key: string?, input: T): T?
    if type(input) ~= "table" then
        return input
    end

    -- If entry has update value, immediately return nil
    local assetInfo = Information.Assets[key] or {}
    local assetUpdate = tonumber(assetInfo.Update or 0)
    local inputUpdate = tonumber(input.Update or 0)
    local maxUpdate = math.max(assetUpdate, inputUpdate)
    if maxUpdate > Information.Update then
        return
    end

    -- If not, check for nested update values and recursively filter them out
    input = table.clone(input)
    for key, value in input do
        input[key] = filterFutureUpdateData(key, value)
    end
    return input
end

local function deepSync(info: {}, newInfo: {})
    local hasChanged = false

    for keyName, newValue in newInfo do
        local oldValue = info[keyName]
        local oldType = type(oldValue)
        local newType = type(newValue)

        if oldType == "table" and oldType == newType then
            local changed = deepSync(oldValue, newValue)
            if changed then
                hasChanged = true
            end
        elseif oldValue ~= newValue then
            info[keyName] = newValue
            hasChanged = true
        end
    end
    return hasChanged
end

local function syncModuleScript(moduleScript: ModuleScript, sheetData: {})
    if lastModDataCache[moduleScript] == sheetData then
        return
    end
    lastModDataCache[moduleScript] = sheetData

    local parsedData, rawData = sheetToTable(sheetData)
    local parserModule = moduleScript:FindFirstChild("Parser")
    if parserModule then
        local clone = parserModule:Clone()
        game.Debris:AddItem(clone, 1)
        parsedData = require(clone)(parsedData, rawData) or parsedData
        clone:Destroy()
    end

    local writerModule = moduleScript:FindFirstChild("Writer")
    local changesMade = false

    if not Information:HasFutureAccess() then
        parsedData = filterFutureUpdateData(nil, parsedData)
    end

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

    if moduleScript.Name == "Items" then
        local Items = require(ReplicatedStorage.Shared.Information.Items)

        for itemName, newInfo in parsedData do
            if not Items[itemName] then
                Items[itemName] = {
                    DisplayName = "Gem",
                    Description = "Valuable gems used to summon powerful allies!",

                    Type = "Item",
                    Rarity = "Mythic",
                    Icon = "rbxassetid://127345120309392"
                }
            end
            deepSync(Items[itemName], newInfo)
        end
    elseif moduleScript.Name == "Units" then
        local Units = require(ReplicatedStorage.Shared.Information.Units)

        for unitName, newInfo in parsedData do
            local unitInfo = Units[unitName]
            if not unitInfo then
                unitInfo = {}
                unitInfo.Summonable = {}
                unitInfo.DisplayName = "Template"
                unitInfo.Description = "This is template!"
                unitInfo.PlacementType = "Ground"

                unitInfo.Type = "Unit"
                unitInfo.Rarity = "Mythic"
                unitInfo.ViewportOffset = CFrame.new(0, 0, 0)

                unitInfo.Archetype = "Physical"
                unitInfo.Element = "Terra"
                unitInfo.PlacementLimit = 4

                unitInfo.UpgradeInfo = {}
                Units[unitName] = unitInfo
            end

            -- Indexes adjusted on server because remotes don't allow broken arrays
            -- (upgrade 0 was being lost)
            local upgradeInfo = newInfo.UpgradeInfo
            local upgradeCount = #upgradeInfo
            local unshiftedUpgradeInfo = table.clone(upgradeInfo)

            for upgrade = 1, upgradeCount do
                upgradeInfo[upgrade - 1] = upgradeInfo[upgrade]
            end
            upgradeInfo[upgradeCount] = nil

            deepSync(unitInfo, newInfo)
            newInfo.ViewportOffset = CFrame.identity
            newInfo.UpgradeInfo = unshiftedUpgradeInfo
        end
    elseif moduleScript.Name == "Equipment" then
        local Equipment = require(ReplicatedStorage.Shared.Information.Equipment)

        for equipmentName, newInfo in parsedData do
            local equipmentInfo = Equipment.Info[equipmentName]
            if not equipmentInfo then
                equipmentInfo = {}
                equipmentInfo.DisplayName = "Template"

                equipmentInfo.Type = "Equipment"
                equipmentInfo.Rarity = "Mythic"
                equipmentInfo.Icon = "rbxassetid://127345120309392"

                equipmentInfo.Stats = {}
                equipmentInfo.Passives = {}
                Equipment.Info[equipmentName] = equipmentInfo
            end
            deepSync(equipmentInfo, newInfo)
            -- equipmentInfo.Stats[1] = { Types = { "Damage" }, Values = { { Min = 1, Max =
            -- 1 } }, } table.insert(equipmentInfo.Stats, { Types = { "Damage", "Range",
            -- "SPA" }, Values = { { Min = 1, Max = 10 }, { Min = 5, Max = 15 }, { Min =
            -- -2, Max = -8 } }, })
        end
    elseif moduleScript.Name == "UnitQuestData" then
        local Module = require(ReplicatedStorage.Shared.Information.Quests)

        deepSync(Module.Quests.Unit, parsedData)
    elseif moduleScript.Name == "UnitTrials" then
        local Module = require(ReplicatedStorage.Shared.Information.UnitTrials)

        deepSync(Module.Info, parsedData)
    elseif moduleScript.Name == "CraftingRecipes" then
        local Module = require(ReplicatedStorage.Shared.Information.Crafting)

        deepSync(Module.Recipes, parsedData)
    elseif moduleScript.Name == "Evolutions" then
        local Module = require(ReplicatedStorage.Shared.Information.Evolutions)

        deepSync(Module.Recipes, parsedData)
    elseif moduleScript.Name == "Traits" then
        local Module = require(ReplicatedStorage.Shared.Information.Traits)

        deepSync(Module.TraitData, parsedData)
    elseif moduleScript.Name == "Titles" then
        local Module = require(ReplicatedStorage.Shared.Information.Titles)

        deepSync(Module, parsedData)
    elseif moduleScript.Name == "Products" then
        local Module = require(ReplicatedStorage.Shared.Information.Products)
        deepSync(Module.List, parsedData)
    elseif moduleScript.Name == "StatusEffects" then
        local Module = require(ReplicatedStorage.Shared.Information.StatusEffects)
        deepSync(Module.Effects, parsedData)
    elseif moduleScript.Name == "Keywords" then
        local Module = require(ReplicatedStorage.Shared.Information.Keywords)
        deepSync(Module.Keywords, parsedData)
    elseif moduleScript.Name == "Passives" then
        local Module = require(ReplicatedStorage.Shared.Information.Passives)
        deepSync(Module.Passives, parsedData)
    elseif moduleScript.Name == "Abilities" then
        local Module = require(ReplicatedStorage.Shared.Information.Abilities)
        deepSync(Module.Abilities, parsedData)
    elseif moduleScript.Name == "Battlepass" then
        local Module = require(ReplicatedStorage.Shared.Information.Battlepass)
        deepSync(Module.Battlepasses, parsedData)
    elseif moduleScript.Name == "Portals" then
        local Module = require(ReplicatedStorage.Shared.Information.Portals)
        deepSync(Module.List, parsedData)
    elseif moduleScript.Name == "StarQuestData" then
        local Module = require(ReplicatedStorage.Shared.Information.Quests)

        deepSync(Module.Quests.Star, parsedData)
    elseif moduleScript.Name == "FishData" then
        local Module = require(ReplicatedStorage.Shared.Information.Items)
        deepSync(Module, parsedData)
        local Items = require(ReplicatedStorage.Shared.Information.Items)

        for itemName, newInfo in parsedData do
            if not Items[itemName] then
                Items[itemName] = {
                    DisplayName = "Gem",
                    Description = "Valuable gems used to summon powerful allies!",

                    Type = "Item",
                    Rarity = "Mythic",
                    Icon = "rbxassetid://127345120309392"
                }
            end
            deepSync(Items[itemName], newInfo)
        end
    elseif moduleScript.Name == "Assets" then
        for assetName, newInfo in parsedData do
            local assetInfo = Information:GetAsset(assetName)
            if not assetInfo then
                local assetType = newInfo.Type
                local templateModule = ReplicatedStorage.Shared.Information.AssetTemplates:FindFirstChild(assetType)
                if not templateModule then
                    continue
                end

                local template = require(templateModule)
                assetInfo = TableUtil.Copy(template, true)
                Information.Assets[assetName] = assetInfo
                deepSync(assetInfo, newInfo)

                local directory = Information:GetAssetTypeDirectory(assetType)
                local infoModule = ReplicatedStorage.Shared.Information:FindFirstChild(directory.Name)
                if infoModule then
                    local module = require(infoModule)
                    for _, infoList in { module, module.List, module.Info } do
                        infoList[assetName] = assetInfo
                    end
                end
            else
                deepSync(assetInfo, newInfo)
            end
        end
    end

    for assetType, assetTypeInfo in Information.AssetTypes do
        local typeInfo = assetTypeInfo.Info
        if not typeInfo then
            continue
        end

        for assetName, assetInfo in typeInfo do
            Information.Assets[assetName] = assetInfo
            assetInfo.Type = assetType
        end
    end

    if changesMade then
        syncedData[moduleScript] = parsedData
    end
end

local function initializeModuleScript(moduleScript: ModuleScript)
    local cachedData = getCachedSheet(moduleScript)
    if not cachedData then
        return
    end

    syncModuleScript(moduleScript, cachedData)
end

local function updateModuleScript(moduleScript: ModuleScript)
    local newData = downloadSheet(moduleScript)
    if not newData then
        return
    end

    syncModuleScript(moduleScript, newData)
end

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

        local success, result = pcall(initializeModuleScript, syncModule)
        if not success then
            print(syncModule)
            warn(`ISSUE INITIALIZING DATA FOR {syncModule.Name} ERROR:`, { result })
            continue
        end
    end
end

-- for _, syncModule: ModuleScript in selectedModules do if not
-- syncModule:IsA("ModuleScript") then continue end if not
-- syncModule:HasTag("GoogleSheetLiveSync") then continue end

--  local success, result = pcall(updateModuleScript, syncModule) if not success then
--  print(syncModule) warn(`ISSUE SYNCING DATA FOR {syncModule.Name} ERROR:`, {result})
--  continue end end

return true
