local ServerScriptService = game:GetService("ServerScriptService")

local MaidClass = require("@packages/Maid")

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Aura: units inside Radius receive Debuffs. Each application is an activation; units
-- already debuffed keep it until they leave (no mid-way cancel). Suppression ends the
-- zone and its debuffs.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local tagInfo = modifier.Data

    modifier:WhileActive(function(activeMaid)
        -- [unit] = { buff } ; only buffs that actually landed (ApplyBuff returns nil on
        -- veto).
        local buffs = {}
        activeMaid:Add(buffs)

        -- Owned by activeMaid, which dies with the modifier (RemoveModifiers) or the
        -- enemy.
        local zone = enemy:CreateZone({
            DetectionMode = "Units",
            Size = tagInfo.Radius,
            FollowOwner = true,
            Hidden = true
        }, activeMaid)

        activeMaid:Add(zone.Entered:Connect(function(unit)
            if not unit or not next(unit) then
                return
            end
            if buffs[unit] then
                return
            end

            modifier:Try("Aura", { Target = unit }, function()
                local applied = {}
                for _, buffData in tagInfo.Debuffs do
                    local buff = enemy:ApplyBuff(unit, buffData)
                    if buff then
                        table.insert(applied, buff)
                    end
                end
                if #applied > 0 then
                    buffs[unit] = applied
                end
            end)
        end))

        activeMaid:Add(zone.Exited:Connect(function(unit)
            local applied = buffs[unit]
            if not applied then
                return
            end
            buffs[unit] = nil

            for _, buff in applied do
                if buff and next(buff) then
                    buff:Destroy()
                end
            end
        end))
    end)
end
