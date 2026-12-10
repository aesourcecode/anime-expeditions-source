local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Fear

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Every Interval seconds, debuffs units in Radius that aren't already feared.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnInterval(TagInfo.Interval, function()
        local unitsInRange = enemy:CastHitbox({ Radius = TagInfo.Radius })

        for _, unit in unitsInRange do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end -- a debuffed unit may retaliate and kill us mid-loop
            if not unit or not next(unit) then
                continue
            end
            if unit:GetAttribute("Fear") then
                continue
            end

            -- First buff that actually landed. A receiver can cancel a debuff mid-apply
            -- (AizenPassive2), in which case ApplyBuff returns nil.
            local buff
            for _, debuffData in TagInfo.Debuffs do
                local buffObj = enemy:ApplyBuff(unit, {
                    Stat = debuffData.Stat,
                    Value = debuffData.Value,
                    Type = debuffData.Type,
                    Duration = debuffData.Duration,
                    SourceText = debuffData.SourceText,
                    Source = enemy:GetId()
                })
                if not buff and buffObj and next(buffObj) and buffObj.Ended then
                    buff = buffObj
                end
            end

            -- Only mark as feared if a debuff stuck; otherwise it can be retried next
            -- interval.
            if buff then
                unit:SetAttribute("Fear", true)
                unit.Maid:GiveTask(buff.Ended:Once(function()
                    if not unit or not next(unit) then
                        return
                    end
                    unit:SetAttribute("Fear", nil)
                end))
            end
        end
    end)
end
