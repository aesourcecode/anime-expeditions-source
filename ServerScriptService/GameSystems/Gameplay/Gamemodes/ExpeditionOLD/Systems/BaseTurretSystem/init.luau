local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

local TurretUnit = require(script.Turret)

local BaseTurretSystem = {}
BaseTurretSystem.__index = BaseTurretSystem

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: GameClass.Class,
        Maid: Maid.Class,
        Zone: ZoneClass.Class,
        CurrentTargetId: string?
    },
    BaseTurretSystem
))

function BaseTurretSystem.new(gameClass: GameClass.Class): Class
    local self = setmetatable({}, BaseTurretSystem)

    self.GameClass = gameClass
    self.Maid = Maid.new()

    self.Zone = nil
    self.CurrentTargetId = nil

    return self
end

function BaseTurretSystem.GetGamePlayerWithTurret(self: Class, preferredGamePlayer): GamePlayerClass.Class?
    local function gamePlayerHasTurret(gamePlayer)
        if not gamePlayer then
            return false
        end

        local hasBaseTurret = self.GameClass:GetExpeditionUpgradeModifier(gamePlayer.PlayerClass, { "BaseTurret" }) or 0
        return hasBaseTurret > 0
    end

    if gamePlayerHasTurret(preferredGamePlayer) then
        return preferredGamePlayer
    end

    for _, gamePlayer in self.GameClass.GamePlayers do
        if gamePlayerHasTurret(gamePlayer) then
            return gamePlayer
        end
    end

    return nil
end

function BaseTurretSystem.Initialize(self: Class)
    local hostGamePlayer = self.GameClass:WaitForQueueHostGamePlayer(30)
    if not hostGamePlayer then
        self:Destroy()
        return
    end

    local turretGamePlayer = self:GetGamePlayerWithTurret(hostGamePlayer)
    if not turretGamePlayer then
        self:Destroy()
        return
    end

    if not self.GameClass.MapClass:IsLoaded() then
        self.GameClass.MapClass.MapLoaded:Wait()
    end

    local payload = self.GameClass.MapClass:GetPayload()
    local turretAttachment = payload and payload:FindFirstChild("TurretCFrame")
    if not turretAttachment then
        warn("no turret attachment")
        return
    end

    local turretOwner = turretGamePlayer.Player
    local payloadId, payloadData, payloadSkinName
    payloadId, payloadData = turretGamePlayer.PlayerClass:GetEquippedPayload()
    payloadSkinName = payloadData and payloadData.Asset

    local mockUnit = {
        Owner = turretOwner,
        CFrame = turretAttachment.WorldCFrame,

        UnitID = "ExpeditionTurret",
        UnitData = {
            Asset = "ExpeditionTurret",
            Skin = payloadId
        },
        SkinName = payloadSkinName and `{payloadSkinName}Turret`,

        Unsellable = true,
        Unupgradeable = true,
        HiddenUnitManager = true,
        DisablePlacementSound = true,
        CanRelocate = false,
        CanNeverRelocate = true,
        IsClone = true, -- This prevents it from being counted in GameUnits in some functions..

        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,

        GameID = self.GameClass.GameID,
        MapID = self.GameClass.MapClass:GetMapID(),
        TimeManager = self.GameClass.TimeManager
    }

    local unit = TurretUnit.new(mockUnit)
    self.Unit = unit
    self.Maid:GiveTask(unit)
    -- I dont know why, but waiting works Ts just gave me a huge headache im so done with
    -- life Update: This was before I added WaitForHost, not sure if this is needed
    -- anymore but it works update again, i've changed it to fallback on the queue data
    -- hostGamePlayer if possible
    self.Maid:GiveTask(self.GameClass.TimeManager:Delay(2, function()
        local resolvedTurretGamePlayer = self:GetGamePlayerWithTurret(
            self.GameClass:GetHostGamePlayer() or hostGamePlayer
        ) or turretGamePlayer
        resolvedTurretGamePlayer:AddGameUnit(unit, {
            Init = true,
            IgnorePlacementCount = true
        })
    end))

    self.Maid:GiveTask(self.GameClass.GameUpgrades.CardApplied:Connect(function(cardKey: string, cardData: {})
        if not cardData.Stat or cardData.Stat ~= "TurretMissile" then
            return
        end
        unit:AddAbility("ExpeditionTurretMissile")
    end))
end

function BaseTurretSystem.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return BaseTurretSystem
