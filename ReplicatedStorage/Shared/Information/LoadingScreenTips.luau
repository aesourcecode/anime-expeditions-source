local Tips = {}
export type PossibleTipTypes = "Game" | "Mechanics"

Tips.Unsorted = {
    "You can fast equip units from your inventory by right-clicking.",
    "You can drag units in your hotbar to move them around quicker.",
    "You can place Phantom units in a stage if you don't have enough Yen.",
    "You can change the Lobby time between Day and Night in settings.",
    "You can join your friend's live match as a spectator."
    -- "Happy birthday coop!",
}

function Tips.GetRandomTip(tipType: PossibleTipTypes?): string
    local list = Tips[tipType] or Tips.Unsorted
    return list[math.random(1, #list)]
end

return Tips
