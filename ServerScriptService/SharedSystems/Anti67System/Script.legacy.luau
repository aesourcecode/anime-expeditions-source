local PlayersService = game:GetService("Players")

local newRandom = Random.new()
local CHANCES = {
    [3574345462] = 50,
    [616318543] = 50,
    [2480376652] = 50,
    ["Default"] = 0.01
}

local function getChance(player: Player)
    return (CHANCES[player.UserId] or CHANCES.Default) / 100
end

local function tryExplode(player)
    local character = player.Character
    if not character then
        return
    end

    local isRng = newRandom:NextNumber() <= getChance(player)
    if not isRng then
        return
    end

    local explosion = Instance.new("Explosion")
    explosion.Parent = workspace
    explosion.Position = character:GetPivot().Position
    game.Debris:AddItem(explosion, 1)
end

local function onPlayerAdded(player: Player)
    player.Chatted:Connect(function(message)
        if string.find(message, "%f[%d]67%f[^%d]") then
            tryExplode(player)
        end
    end)
end

PlayersService.PlayerAdded:Connect(onPlayerAdded)
