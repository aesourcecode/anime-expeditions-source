local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local Types = require(Shared:WaitForChild("Types"))
local VFXMaid = require(Shared:WaitForChild("VFXMaid"))
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitPlacementVFX = VisualEffects:WaitForChild("UnitEffects")

local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local localPlayer = Players.LocalPlayer
local DISABLED_CFRAME = CFrame.new(1e9, 1e9, 1e9)
local otherUnitVFXEnabled = true
local ownUnitVFXEnabled = true

local pendingAttackEvents = {}
local vfxExpirations = {}

local pendingAttackCount = 0
local SWEEP_BUDGET_PER_FRAME = 0.001

-- Counted on `clock`, so a slowed or stopped unit's VFX isn't cut short
local function scheduleVFXExpiry(vfxMaid, delaySeconds: number, clock: TimeManager.Class)
    vfxExpirations[vfxMaid] = { Remaining = delaySeconds, Clock = clock }
end

local function cancelVFXExpiry(vfxMaid)
    vfxExpirations[vfxMaid] = nil
end

RunService.Heartbeat:Connect(function(deltaTime: number)
    if not next(vfxExpirations) then
        return
    end

    local deadline = os.clock() + SWEEP_BUDGET_PER_FRAME
    local overBudget = false

    for vfxMaid, expiry in vfxExpirations do
        local clock = expiry.Clock
        expiry.Remaining -= deltaTime * (if next(clock) then clock:GetCurrentSpeed() else 1)

        if expiry.Remaining <= 0 and not overBudget then
            vfxExpirations[vfxMaid] = nil
            vfxMaid:Destroy()
            overBudget = os.clock() >= deadline
        end
    end
end)

local function queueAttackEvent(handler: (...any) -> (), ...)
    pendingAttackCount += 1
    pendingAttackEvents[pendingAttackCount] = { handler = handler, args = table.pack(...) }
end

RunService.Heartbeat:Connect(function()
    if pendingAttackCount == 0 then
        return
    end

    local processing = pendingAttackEvents
    local count = pendingAttackCount
    pendingAttackEvents = {}
    pendingAttackCount = 0

    for index = 1, count do
        local entry = processing[index]
        local success, err = pcall(entry.handler, table.unpack(entry.args, 1, entry.args.n))
        if not success then
            warn(err)
        end
    end
end)

local function playSkillVFX(
    unitModel: Model,
    vfxMaid: Maid.Class,
    timeManager: TimeManager.Class,
    unitStats: {},
    attackSpeed: number?,

    skillName: string,
    vfxInfo: Types.UnitVFXInfo,
    replica: ReplicaClient.Replica,
    onTimeManager: ((TimeManager.Class) -> ())? -- gets this VFX's own time manager before it starts
)
    local vfxName = Information:GetUnitVFXName(vfxInfo.VFXName or unitModel.Name)

    local skillModule = AssetLoader:GetVFXAsset(vfxName, skillName)
    if not skillModule then
        return
    end

    local skillFunction = require(skillModule)
    local skillInfo = Information:GetUnitSkillInfo(unitModel.Name, skillName)
    local visualModel = unitModel:FindFirstChild("VisualModel")
    local newTimeManager = timeManager:Derive((skillInfo.AttackSpeed or 1) * (attackSpeed or 1))

    local parameters: Types.SkillParameters = vfxInfo
    parameters.VFXName = vfxName
    parameters.TimeManager = newTimeManager
    parameters.VFXMaid = vfxMaid
    parameters.UnitStats = unitStats
    parameters.Replica = replica
    parameters.SkillInfo = skillInfo

    vfxMaid:GiveTask(newTimeManager)
    if onTimeManager then
        onTimeManager(newTimeManager)
    end
    task.wait()
    local success, result = pcall(skillFunction.Start, skillFunction, visualModel, parameters)
    if not success then
        warn(`[UnitVFX]:`, result)
    end
end

-- Each loaded unit's clock, for VFX that play for a unit without going through its
-- attacks
local unitClocks: { [Model]: TimeManager.Class } = {}

-- ERRRRRR, Ig this works for skills without unit model
Nodes.PLAY_SKILL_VFX:Connect(function(vfxInfo: {
    VFXName: string,
    SkillName: string,
    UnitCFrame: CFrame,
    TargetCFrame: CFrame,
    Model: Model?,
    UnitId: string?
})
    local vfxName = Information:GetUnitVFXName(vfxInfo.VFXName)
    local skillModule = AssetLoader:GetVFXAsset(vfxName, vfxInfo.SkillName)
    if not skillModule then
        warn(`COULD NOT GET SKILL MODULE!!!!`)
        return
    end

    local skillFunction = require(skillModule)
    local skillInfo = Information:GetUnitSkillInfo(vfxInfo.VFXName, vfxInfo.SkillName)
    local model = vfxInfo.Model

    if vfxInfo.UnitID then
        local requestedModel = Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(vfxInfo.UnitID)
        model = requestedModel or model
    end

    -- On its unit's clock, so it slows with the unit. Real time when it has no unit
    local unitClock = model and unitClocks[model]
    local vfxMaid = VFXMaid.new()
    local timeManager = if unitClock then unitClock:Derive() else TimeManager.new(1)
    vfxMaid:GiveTask(timeManager)

    local parameters: Types.SkillParameters = TableUtils.Merge(vfxInfo, {
        VFXName = vfxName,
        TimeManager = timeManager,
        VFXMaid = vfxMaid,
        UnitStats = {},
        Replica = nil,
        SkillInfo = skillInfo
    })

    local thread
    thread = task.spawn(function()
        task.wait()
        local success, err = pcall(skillFunction.Start, skillFunction, model, parameters)
        if not success then
            warn(err)
        end

        scheduleVFXExpiry(vfxMaid, 2, timeManager)
        thread = nil
    end)

    vfxMaid:Add(function()
        if thread then
            pcall(task.cancel, thread)
            thread = nil
        end
    end)
end)

Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(unitModel: Model, replica: ReplicaClient.Replica)
    local playerReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(localPlayer)
    if not playerReplica then
        warn(`player replica not found for player {localPlayer.Name}`)
        return
    end

    local playerData = playerReplica.Data
    local replicaData = replica.Data
    local initialSpeed = replicaData.Speed
    local unitData = replicaData.UnitData
    local unitName = unitData.Asset
    local unitOwner = replicaData.Owner

    local visualModel: Model = unitModel:FindFirstChild("VisualModel")
    local otherUnitsEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("OtherUnitsEnabled")
    -- Cast Placement vfx
    local function isUnitVFXDisabled()
        local settings = playerReplica.Data.Settings
        local disabledVFX = settings and settings.DisabledVFX
        return UnitUtils:IsUnitVFXDisabled(disabledVFX, unitName)
    end
    Utils:CastVFX(UnitPlacementVFX:WaitForChild("Placement"), replicaData.CFrame)

    -- // Time Manager
    local timeManager = TimeManager.new(initialSpeed)
    replica.Maid:Add(timeManager)

    replica:OnSet({ "Speed" }, function(newSpeed: number)
        timeManager:SetSpeed(newSpeed)
    end)

    unitClocks[unitModel] = timeManager
    replica.Maid:Add(function()
        unitClocks[unitModel] = nil
    end)

    -- // Placement VFX
    local placementVFXThread = task.spawn(function()
        if isUnitVFXDisabled() then
            return
        end
        local placementVFXMaid = VFXMaid.new()
        local unitStats = replica.Data.CurrentStats
        local args = { "PlacementVFX", { UnitCFrame = unitModel:GetPivot() }, replica }
        playSkillVFX(unitModel, placementVFXMaid, timeManager, unitStats, 1, table.unpack(args))
        replica.Maid:Add(function()
            placementVFXMaid:Destroy(true)
        end)
    end)

    replica.Maid:Add(function()
        pcall(task.cancel, placementVFXThread)
        placementVFXThread = nil
    end)

    -- Accessory PlacementVFX
    local accessoryPlacementVFXThread = task.spawn(function()
        if isUnitVFXDisabled() then
            return
        end
        local accessoryName = replicaData.AccessoryName
        if not accessoryName then
            return
        end

        local accessoryFolder = AssetLoader:GetAsset(accessoryName)
        local placementVFXModule = accessoryFolder and accessoryFolder:FindFirstChild("PlacementVFX")
        if not placementVFXModule then
            return
        end

        local success, skillFunction = pcall(require, placementVFXModule)
        if not success or not skillFunction or not skillFunction.Start then
            return
        end

        pcall(skillFunction.Start, skillFunction, unitModel, { TimeManager = timeManager })
    end)

    replica.Maid:Add(function()
        pcall(task.cancel, accessoryPlacementVFXThread)
        accessoryPlacementVFXThread = nil
    end)

    -- // Attack VFX
    local vfxThread = nil
    local vfxMaid = VFXMaid.new()
    replica.Maid:Add(function()
        cancelVFXExpiry(vfxMaid)
        vfxMaid:Destroy(true)
    end)

    local function canPlayVFX()
        if unitOwner == localPlayer and not ownUnitVFXEnabled then
            return
        end
        if unitOwner ~= localPlayer and not otherUnitVFXEnabled then
            return
        end
        if unitOwner ~= localPlayer and not otherUnitsEnabled then
            return
        end
        return true
    end

    -- // Persistent VFX (e.g. domains) One maid per skill, separate from the attack
    -- vfxMaid, so attacks, stuns and StopAttack don't cut them
    local persistentVFXMaids = {}

    local function stopPersistentVFX(skillName: string)
        local persistentMaid = persistentVFXMaids[skillName]
        if not persistentMaid then
            return
        end

        persistentVFXMaids[skillName] = nil
        cancelVFXExpiry(persistentMaid)
        persistentMaid:Destroy(true)
    end

    local function stopAllPersistentVFX()
        for skillName in table.clone(persistentVFXMaids) do
            stopPersistentVFX(skillName)
        end
    end

    local function playPersistentVFX(skillName: string, vfxInfo: Types.UnitVFXInfo)
        stopPersistentVFX(skillName)
        if not canPlayVFX() then
            return
        end

        local persistentMaid = VFXMaid.new()
        persistentVFXMaids[skillName] = persistentMaid

        -- Timed by the server in seconds, so it follows game speed but not the unit's
        -- attack speed
        local thread = task.spawn(function()
            playSkillVFX(
                unitModel,
                persistentMaid,
                timeManager,
                replica.Data.CurrentStats,
                1,
                skillName,
                vfxInfo,
                replica
            )
            scheduleVFXExpiry(persistentMaid, 2, timeManager)
        end)

        persistentMaid:GiveTask(function()
            pcall(task.cancel, thread)
            if persistentVFXMaids[skillName] == persistentMaid then
                persistentVFXMaids[skillName] = nil
            end
        end)
    end

    replica.Maid:Add(stopAllPersistentVFX)

    -- // Overlapping attack VFX (UnitVFXInfo.Overlap) Each runs on its own maid so the
    -- next attack doesn't cut its effects. Any newer attack VFX stops the older ones'
    -- animations (TimeManager.StopAnimations), so only the latest body animation shows
    type OverlapVFX = { Maid: any, TimeManager: TimeManager.Class?, Superseded: boolean? }
    local overlapVFX: { OverlapVFX } = {} -- oldest first

    local function destroyOverlapVFX(entry: OverlapVFX, forceDestroy: boolean?)
        local index = table.find(overlapVFX, entry)
        if index then
            table.remove(overlapVFX, index)
        end

        -- Tracks are shared per model and animation, so a superseded VFX's tracks may be
        -- playing for a newer one: let go of them instead of stopping them
        if entry.Superseded then
            for key, maidTask in entry.Maid._tasks do
                if typeof(maidTask) == "Instance" and maidTask:IsA("AnimationTrack") then
                    entry.Maid._tasks[key] = nil
                end
            end
        end
        entry.Maid:Destroy(forceDestroy)
    end

    local function stopAllOverlapVFX()
        for _, entry in table.clone(overlapVFX) do
            destroyOverlapVFX(entry, true)
        end
    end

    local function supersedeOverlapVFX()
        for _, entry in overlapVFX do
            entry.Superseded = true
            if entry.TimeManager then
                entry.TimeManager:StopAnimations()
            end
        end
    end

    local function playOverlapVFX(skillName: string, vfxInfo: Types.UnitVFXInfo)
        supersedeOverlapVFX()
        if not canPlayVFX() then
            return
        end

        local entry: OverlapVFX = { Maid = VFXMaid.new() }
        table.insert(overlapVFX, entry)

        -- Its time manager may only exist once the VFX asset has loaded, by when a newer
        -- VFX may have superseded it already
        local function onTimeManager(newTimeManager: TimeManager.Class)
            entry.TimeManager = newTimeManager
            if entry.Superseded then
                newTimeManager:StopAnimations()
            end
        end

        local thread = task.spawn(function()
            local unitStats = replica.Data.CurrentStats
            local attackSpeed = unitStats and unitStats.AttackSpeed or 1
            playSkillVFX(
                unitModel,
                entry.Maid,
                timeManager,
                unitStats,
                attackSpeed,
                skillName,
                vfxInfo,
                replica,
                onTimeManager
            )

            -- Lets its last effects finish, like the attack vfxMaid's expiry
            timeManager:Wait(2)
            destroyOverlapVFX(entry)
        end)

        entry.Maid:GiveTask(function()
            pcall(task.cancel, thread)
        end)

        -- Restore previous CFrame once the last overlapping VFX ends (it's removed from
        -- overlapVFX first)
        entry.Maid:GiveTask(function()
            if #overlapVFX > 0 then
                return
            end
            if not visualModel or not visualModel.Parent then
                return
            end
            if not canPlayVFX() then
                return
            end

            local modelPivot = replica.Data.CFrame
            local visualModelPivot = visualModel:GetPivot()
            local newCFrame = CFrame.new(modelPivot.Position) * CFrame.Angles(visualModelPivot:ToEulerAnglesXYZ())
            visualModel:PivotTo(newCFrame)
        end)
    end

    replica.Maid:Add(stopAllOverlapVFX)

    -- Listen to setting changes
    replica.Maid:Add(Nodes.BIND_SETTING:InvokeSelf("OtherUnitsEnabled", function(doShow: boolean)
        otherUnitsEnabled = doShow

        if unitOwner ~= localPlayer and not otherUnitsEnabled then
            cancelVFXExpiry(vfxMaid)
            vfxMaid:Destroy(true)
            stopAllPersistentVFX()
            stopAllOverlapVFX()
            visualModel:PivotTo(DISABLED_CFRAME)
        else
            visualModel:PivotTo(replica.Data.CFrame)
        end
    end))

    local function handleAttackEvent(...)
        -- Persistent VFX are routed first so they don't take over (or cut) the attack
        -- vfxMaid
        local eventName, eventInfo = ...
        if eventName == "StopVFX" and type(eventInfo) == "string" then
            stopPersistentVFX(eventInfo)
            return
        end
        if type(eventInfo) == "table" and eventInfo.Persistent then
            playPersistentVFX(eventName, eventInfo)
            return
        end
        if type(eventInfo) == "table" and eventInfo.Overlap then
            playOverlapVFX(eventName, eventInfo)
            return
        end

        -- Stopping or moving cuts every attack VFX; a new attack takes the body from
        -- overlapping ones
        if eventName == "StopVFX" or eventName == "MoveTo" then
            stopAllOverlapVFX()
        else
            supersedeOverlapVFX()
        end

        if vfxThread and vfxMaid then
            vfxMaid:Destroy()
        end

        -- Collect args
        local args = { ... }
        table.insert(args, replica)

        -- Stop vfx
        if args[1] == "StopVFX" then
            cancelVFXExpiry(vfxMaid)
            vfxMaid:Destroy(true)
            return
        end

        -- Too lazy to move all args will do later update: i did not move it :ricky:
        if args[1] == "MoveTo" then
            cancelVFXExpiry(vfxMaid)
            vfxMaid:Destroy(true)
            return
        end

        -- A new VFX is taking over this maid — drop any expiry left over from the
        -- previous VFX, or the sweep will destroy the maid mid-animation
        cancelVFXExpiry(vfxMaid)

        -- Spawn VFX thread
        vfxThread = task.spawn(function()
            if not canPlayVFX() then
                return
            end
            local unitStats = replica.Data.CurrentStats
            local attackSpeed = unitStats and unitStats.AttackSpeed or 1
            playSkillVFX(unitModel, vfxMaid, timeManager, unitStats, attackSpeed, table.unpack(args))
            scheduleVFXExpiry(vfxMaid, 2, timeManager)
        end)

        -- Restore previous CFrame
        vfxMaid:GiveTask(function()
            if not visualModel or not visualModel.Parent then
                return
            end
            if not canPlayVFX() then
                return
            end

            local modelPivot = replica.Data.CFrame
            local visualModelPivot = visualModel:GetPivot()
            local newCFrame = CFrame.new(modelPivot.Position) * CFrame.Angles(visualModelPivot:ToEulerAnglesXYZ())
            visualModel:PivotTo(newCFrame)
        end)

        vfxMaid:GiveTask(function()
            if vfxThread then
                pcall(task.cancel, vfxThread)
                vfxThread = nil
            end
        end)
    end

    replica.OnClientEvent:Connect(function(...)
        queueAttackEvent(handleAttackEvent, ...)
    end)

    -- // On Stunned
    replica:OnSet({ "Stunned" }, function(newState)
        if newState then
            stopAllOverlapVFX()
            vfxMaid:Destroy()
        end
    end)
end)

Nodes.BIND_SETTING:InvokeSelf("OtherUnitVFXEnabled", function(doShow: boolean)
    otherUnitVFXEnabled = doShow
end)

Nodes.BIND_SETTING:InvokeSelf("OwnUnitVFXEnabled", function(doShow: boolean)
    ownUnitVFXEnabled = doShow
end)
