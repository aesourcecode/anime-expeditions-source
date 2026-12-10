-- Read server-owned match membership and the current character/unit at impact.
local Targets = {}

-- Snapshot living actors that belong to the current match.
function Targets.Get(gameClass, kinds)
    local result = {}
    if kinds.Players then
        for player, gamePlayer in gameClass.GamePlayers do
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 and player.Parent == game.Players then
                table.insert(result, {
                    Key = character,
                    Kind = "Player",
                    Player = player,
                    GamePlayer = gamePlayer,
                    Character = character,
                    Root = root,
                    Humanoid = humanoid,
                    Position = root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0),
                    Padding = math.min(root.Size.X, root.Size.Z) / 2
                })
            end
        end
    end
    if kinds.Units then
        for id, unit in gameClass:GetGamePlayerUnits() do
            if next(unit) and not unit.IsDestroying and unit:IsActive() then
                table.insert(result, {
                    Key = unit,
                    Kind = "Unit",
                    Unit = unit,
                    Id = id,
                    Position = unit:GetCFrame().Position,
                    Padding = 0
                })
            end
        end
    end
    return result
end

-- Recheck membership and actor identity immediately before a hit.
function Targets.IsValid(gameClass, target)
    if not next(gameClass) or not gameClass:IsActive() then
        return false
    end
    if target.Kind == "Player" then
        return target.Player.Parent == game.Players
            and gameClass.GamePlayers[target.Player] == target.GamePlayer
            and target.Player.Character == target.Character
            and target.Root.Parent == target.Character
            and target.Humanoid.Parent == target.Character
            and target.Humanoid.Health > 0
    end
    local unit = target.Unit
    return unit
        and next(unit) ~= nil
        and not unit.IsDestroying
        and unit:IsActive()
        and gameClass:GetGamePlayerUnits()[target.Id] == unit
end

return Targets
