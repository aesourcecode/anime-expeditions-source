local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local Rules = require(ReplicatedStorage.Shared.ActUnlocks)
local Item = script.Name
local Definition = Rules.Items[Item]
local locks = setmetatable({}, { __mode = "k" })
local Handler = {}

function Handler.Use(playerClass)
    if locks[playerClass] then
        return false
    end
    local label = Rules.GetLabel(Information, Definition)
    if Rules.IsUnlocked(playerClass:Get({ "UnlockedActs" }), Definition) then
        playerClass:SendWarning(`{label} is already unlocked. Your item has not been used.`)
        return false
    end
    locks[playerClass] = true
    local ok, result = pcall(function()
        if not playerClass:TryRemoveItem(Item, 1) then
            return false
        end
        playerClass:ReconcileSet({ "UnlockedActs", Definition.Gamemode, Definition.MapName, Definition.ActName }, true)
        playerClass:SendSuccess(`{label} permanently unlocked! Select it in the Raid menu.`)
        return true
    end)
    locks[playerClass] = nil
    if not ok then
        error(result)
    end
    return result
end

return Handler
