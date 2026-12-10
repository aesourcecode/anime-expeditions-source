local Maid = require("@packages/Maid")

local PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
local UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")
local WhitebeardKit = require("./WhitebeardKit")

local ONE_PIECE = "OnePieceCategory"
local WORLDS_STRONGEST = { "Whitebeard", "WhitebeardEVO" }
local DEBUFF_DURATION_MULTIPLIER = 0.5

local function canJoinCrew(otherUnit: UnitClass.Class): boolean
    local tags = otherUnit:GetTags() :: any
    local isOnePiece = tags ~= nil and tags[ONE_PIECE] == true
    return isOnePiece and not table.find(WORLDS_STRONGEST, otherUnit:GetUnitName())
end

return function(unit: UnitClass.Class, _parameters, maid: Maid.Class)
    local crew = Maid.new()
    maid:Add(crew)

    local function isDisowned(crewMember: UnitClass.Class): boolean
        return WhitebeardKit.GetRageTarget(unit) == crewMember
    end

    local function joinCrew(otherUnit: UnitClass.Class)
        if not canJoinCrew(otherUnit) then
            return
        end

        crew[otherUnit] = {
            otherUnit:BeforeStunApplied(function(stunData)
                if stunData.Duration <= 0 or isDisowned(otherUnit) then
                    return
                end

                unit:Stun({ Duration = stunData.Duration, Source = stunData.Source })
                stunData.Duration = 0
            end),

            otherUnit:BeforeBuffReceived(function(data: UnitClass.BuffReceiveData)
                if data.Canceled or not data.IsDebuff or isDisowned(otherUnit) then
                    return
                end

                data.RedirectTo = unit
            end)
        }
    end

    local function leaveCrew(otherUnit: UnitClass.Class)
        crew[otherUnit] = nil
    end

    maid:Add(PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, joinCrew, leaveCrew))

    maid:Add(unit:BeforeStunApplied(function(stunData)
        stunData.Duration = 0
    end))

    maid:Add(unit:BeforeBuffReceived(function(data: UnitClass.BuffReceiveData)
        if data.Canceled or not data.IsDebuff then
            return
        end

        local duration = data.Buff:GetDuration()
        if duration and duration > 0 then
            data.Buff:SetDuration(duration * DEBUFF_DURATION_MULTIPLIER)
        end
    end))
end
