local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local config = GameUpgradesInfo:GetBonus(script.Name)

    -- PayloadSpeed is handled by Expedition.SetPayloadSpeed reading GetCalculatedStat
    -- Apply as a buff so GetCalculatedStat picks it up
    self:ApplyBuff({
        Stat = "PayloadSpeed",
        Value = config.Value,
        Type = "Add",
        IsGameBuff = true
    })

    -- EXP multiplier
    self:ApplyBuff({
        Stat = "PayloadEXP",
        Value = config.BonusMulti,
        Type = "Add",
        IsGameBuff = true
    })

    warn("applied both buffs")
end
