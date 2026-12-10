local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local ClientData = require(FusionPackage.ClientData)
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local ImportBatcher = require(FusionPackage.Utils.ImportBatcher)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local peek = Fusion.peek

local lastSelectedId
local localPlayer = Players.LocalPlayer
local showUnitPreviewOnPlacement = true
local gameUnitModels = peek(Dependencies.GameUnitModels)

local importBatcher = ImportBatcher.new({
    Interval = 1 / 10,
    MaxStateDepth = 1,
    Label = "GameUnits",

    Set = Dependencies.SetGameUnits,
    SetPath = Dependencies.SetGameUnitsPath
})

local ALLOWED_MENUS_WHEN_SELECTING = { -- idk which name would be good enough
    "UnitManager",
    "StageInfo"
}

local modelsUpdateQueued = false
local function queueModelsUpdate()
    if modelsUpdateQueued then
        return
    end
    modelsUpdateQueued = true

    task.defer(function()
        modelsUpdateQueued = false
        Dependencies.GameUnitModels:set(gameUnitModels)
    end)
end

local function addUnitReplica(unitModel: Model, replica: ReplicaClient.Replica)
    ClientData.Units:Set(unitModel, replica)
    importBatcher:TrackReplica(unitModel, replica, true)

    -- Index models by unit's id
    local gameUnitId = tostring(replica.Id)
    gameUnitModels[gameUnitId] = unitModel
    queueModelsUpdate()

    replica.Maid:Add(function()
        gameUnitModels[gameUnitId] = nil
        queueModelsUpdate()
    end)

    if
        showUnitPreviewOnPlacement
        and replica.Data.Owner == localPlayer
        and replica.Data.SelectedOnPlacement ~= false
    then
        local activeMenu = peek(Shared.ActiveMenu)

        local selectedInstance = Nodes.SELECTED_INSTANCE:Get()

        if not activeMenu or table.find(ALLOWED_MENUS_WHEN_SELECTING, activeMenu) or selectedInstance ~= nil then
            task.delay(0, function()
                if unitModel.Parent then
                    Nodes.SELECTED_INSTANCE:Set(unitModel)
                end
            end)
        end
    end
end
Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(addUnitReplica)
Nodes.CLIENT_PHANTOM_MODEL_LOADED:Connect(addUnitReplica)

Nodes.BIND_SETTING:InvokeSelf("SelectOnPlacement", function(doShow: boolean)
    showUnitPreviewOnPlacement = doShow
end)

-- If currently selected phantom unit is auto-placed, re-select the corresponding newly
-- placed unit
Nodes.PHANTOM_UNIT_PLACED:Connect(function(phantomId, newId)
    if lastSelectedId == phantomId and gameUnitModels[newId] then
        Nodes.SELECTED_INSTANCE:Set(gameUnitModels[newId])
    end
end)
Nodes.SELECTED_INSTANCE:GetSignal():Connect(function(newSelection: any)
    local gameUnits = peek(Dependencies.GameUnits)
    local gameUnitData = peek(gameUnits[newSelection]) or {}
    local newId = gameUnitData.ID

    if newId then
        lastSelectedId = newId
    elseif lastSelectedId then
        local idToClear = lastSelectedId

        task.delay(0.5, function()
            if lastSelectedId == idToClear then
                lastSelectedId = nil
            end
        end)
    end
end)
