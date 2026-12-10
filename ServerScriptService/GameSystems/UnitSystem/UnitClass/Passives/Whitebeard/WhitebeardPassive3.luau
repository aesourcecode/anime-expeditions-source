local Maid = require("@packages/Maid")

local PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
local UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")
const UnitPlacementUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitPlacementUtils")
local WhitebeardKit = require("./WhitebeardKit")

local MOLTEN_JUSTICE = "AkainuEVO"
local STUN = "Stun"
local TELEPORT_DISTANCE = 4

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageIncrease = (parameters[1] or 50) / 100
    local rangeIncrease = (parameters[2] or 25) / 100
    local stunDuration = parameters[3] or 1
    local passiveName = parameters.Passive or script.Name

    local moltenJusticeInRange: { [UnitClass.Class]: true } = {}
    local rageDamage = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = "$" .. passiveName
    })
    local rageRange = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Range",
        Type = "Multiply",
        SourceText = "$" .. passiveName
    })

    const function teleportBehind(moltenJustice: UnitClass.Class)
        const spot = UnitPlacementUtils:FindPlacementNextTo(unit, moltenJustice, CFrame.new(0, 0, TELEPORT_DISTANCE))
        if not spot then
            return
        end

        const moltenPosition = moltenJustice:GetPosition()
        const facing = Vector3.new(moltenPosition.X, spot.Position.Y, moltenPosition.Z)

        unit:StopAttack()
        unit:SetCFrame(CFrame.lookAt(spot.Position, facing), true)
    end

    local function updateRage()
        local rageTarget = WhitebeardKit.GetRageTarget(unit)
        if rageTarget and moltenJusticeInRange[rageTarget] then
            return
        end

        rageTarget = next(moltenJusticeInRange)
        WhitebeardKit.SetRageTarget(unit, rageTarget)
        rageDamage:Set(if rageTarget then damageIncrease else 0)
        rageRange:Set(if rageTarget then rangeIncrease else 0)

        if rageTarget then
            teleportBehind(rageTarget)
        end
    end

    maid:Add(PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, function(otherUnit)
        if otherUnit:GetUnitName() ~= MOLTEN_JUSTICE then
            return
        end

        moltenJusticeInRange[otherUnit] = true
        updateRage()
    end, function(otherUnit)
        if not moltenJusticeInRange[otherUnit] then
            return
        end

        moltenJusticeInRange[otherUnit] = nil
        updateRage()
    end))
    maid:Add(function()
        WhitebeardKit.SetRageTarget(unit, nil)
    end)

    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        const rageTarget = WhitebeardKit.GetRageTarget(unit)
        if not rageTarget then
            return
        end

        attackParams.TargetCFrame = rageTarget:GetCFrame()
        attackParams.IgnoreTarget = true
    end))

    maid:Add(unit.AttackTicked:Connect(function()
        const rageTarget = WhitebeardKit.GetRageTarget(unit)
        if not rageTarget then
            return
        end

        unit:ApplyStatusEffectToUnit(rageTarget, STUN, { Duration = stunDuration, Uncleansable = true })
    end))

    maid:Add(unit:BeforeStatusEffectApplied(function(effectParams)
        if effectParams.EffectName == STUN and WhitebeardKit.GetRageTarget(unit) then
            effectParams.Uncleansable = true
        end
    end))
end
