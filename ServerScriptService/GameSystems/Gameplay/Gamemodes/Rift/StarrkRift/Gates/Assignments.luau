local Constants = require(script.Parent.Constants)
local Maid = require("@packages/Maid")
local Paths = require(script.Parent.Paths)

local Assignments = {}

function Assignments.ShowGate(game, pathIndex: number, expireSeconds: number?)
    local position = Paths.GetPathStart(game, pathIndex)
    if not position then
        warn(`no start position for path {pathIndex}, gate billboard was not shown`)
        return
    end
    Paths.SetMarker(game, pathIndex, position, "SEND UNIT", expireSeconds)
end

function Assignments.ClearGate(game, pathIndex: number)
    Paths.SetMarker(game, pathIndex, nil)
end

function Assignments.Reset(game)
    game.RelocateChargeGrant = 0
    for _, gamePlayer in game.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            unit.ClearingGate = false
            unit.RelocateCharges = 0
        end
    end
end

local function ApplyPlayerRelocate(game, gamePlayer)
    for _, unit in gamePlayer.GameUnits do
        if unit.RelocateCharges == nil then
            unit.RelocateCharges = game.RelocateChargeGrant or 0
        end
        if unit.ClearingGate then
            unit:SetCanRelocate(false)
        else
            unit:SetCanRelocate(unit.RelocateCharges > 0)
        end
    end
end

function Assignments.SetUnitsRelocatable(game)
    if game.GateRelocateMaid then
        game.GateRelocateMaid:DoCleaning()
        game.GateRelocateMaid = nil
    end

    local connectionMaid = Maid.new()

    local function connectGamePlayer(gamePlayer)
        ApplyPlayerRelocate(game, gamePlayer)
        connectionMaid:GiveTask(gamePlayer.UnitPlaced:Connect(function(newUnit)
            newUnit.RelocateCharges = game.RelocateChargeGrant or 0
            newUnit:SetCanRelocate(newUnit.RelocateCharges > 0 and not newUnit.ClearingGate)
            Assignments.PublishAssignments(game)
        end))
    end

    for _, gamePlayer in game.GamePlayers do
        connectGamePlayer(gamePlayer)
    end

    connectionMaid:GiveTask(game.GamePlayerAdded:Connect(function(gamePlayer)
        connectGamePlayer(gamePlayer)
    end))

    game.GateRelocateMaid = connectionMaid
    Assignments.LockClearingUnits(game)
end

-- 'Clearing' as in the unit who is defeating the gate
function Assignments.LockClearingUnits(game)
    for _, gate in game.Gates do
        if not (gate.Open or gate.Opening) or not gate.Closing or not gate.SentUnitId then
            continue
        end

        local gamePlayer = game:GetGamePlayer(gate.SentPlayer)
        local sentUnit = gamePlayer and gamePlayer.GameUnits[gate.SentUnitId]
        if sentUnit then
            sentUnit.ClearingGate = true
            sentUnit:SetCanRelocate(false)
            sentUnit:SetSellable(false)
        end
    end
end

-- Replicate presentation data; the existing gate state remains authoritative.
function Assignments.PublishAssignments(game)
    for _, gamePlayer in game.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            unit.Replica:Set({ "RiftGateAssignment" }, {
                Status = "Idle",
                RelocateCharges = unit.RelocateCharges or 0,
                RelocateChargeCap = Constants.RelocateChargeCap
            })
        end
    end
end

function Assignments.RefreshUnitRelocate(game)
    Assignments.LockClearingUnits(game)
    Assignments.SetUnitsRelocatable(game)
    Assignments.PublishAssignments(game)
end

function Assignments.RestoreRelocateCharges(game)
    game.RelocateChargeGrant = Constants.RelocateChargeCap
    for _, gamePlayer in game.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            unit.RelocateCharges = Constants.RelocateChargeCap
        end
    end
    for _, gate in game.Gates do
        gate.ReturnMove = nil
    end
    Assignments.RefreshUnitRelocate(game)
end

function Assignments.ConsumeRelocateCharge(game, unit)
    local charges = unit.RelocateCharges or 0
    if charges <= 0 then
        return
    end
    unit.RelocateCharges = charges - 1
    Assignments.RefreshUnitRelocate(game)
end

function Assignments.UnitHasReturnMove(game, player: Player, unitId: string): boolean
    for _, gate in game.Gates do
        if gate.ReturnMove and gate.SentPlayer == player and gate.SentUnitId == unitId then
            return true
        end
    end
    return false
end

function Assignments.ConsumeReturnMove(game, player: Player, unitId: string)
    local consumed = false
    for _, gate in game.Gates do
        if gate.ReturnMove and gate.SentPlayer == player and gate.SentUnitId == unitId then
            gate.ReturnMove = false
            consumed = true
        end
    end
    if not consumed then
        return
    end

    Assignments.PublishAssignments(game)
end

function Assignments.WatchRelocate(game, gamePlayer)
    if gamePlayer.StarrkRelocateWrapped then
        return
    end
    gamePlayer.StarrkRelocateWrapped = true

    local tryRelocateUnit = gamePlayer.TryRelocateUnit
    gamePlayer.TryRelocateUnit = function(self, gameUnitId, placementCFrame)
        local unit = self.GameUnits[gameUnitId]
        if not unit then
            return false
        end
        if unit.ClearingGate then
            self.PlayerClass:SendWarning("That unit is clearing a gate.")
            return false
        end
        if (unit.RelocateCharges or 0) <= 0 then
            self.PlayerClass:SendWarning("That unit cannot relocate right now.")
            return false
        end

        local moved = tryRelocateUnit(self, gameUnitId, placementCFrame)
        if not moved then
            return false
        end

        Assignments.ConsumeRelocateCharge(game, unit)
        Assignments.ConsumeReturnMove(game, self.Player, gameUnitId)
        return true
    end
end

return Assignments
