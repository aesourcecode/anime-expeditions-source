-- 5.0 Trick or Treat notification hook. Server-only: the door logic fires
-- Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Treat", candyCornAmount)
-- Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Trick") This only notifies the player;
-- granting candy corn and teleporting stay with the door logic. Fire "Trick" a moment
-- before teleporting so the banner is seen (TRICK_WARNING_DURATION).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses) :: any

const TREAT_LIFETIME = 5
const TRICK_WARNING_DURATION = 4
const TRICK_COLOR = Color3.fromRGB(150, 60, 220)

local function onResult(player: unknown, result: unknown, amount: unknown)
    if typeof(player) ~= "Instance" or not player:IsA("Player") then
        return
    end
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if result == "Treat" then
        local candy = if typeof(amount) == "number" and amount == amount then math.max(math.floor(amount), 0) else 0
        local currencyName = Information:GetAssetDisplayName("CandyCorn") or "Candy Corn"
        playerClass:SendSuccess(`Treat! +{candy} {currencyName}`, TREAT_LIFETIME)
    elseif result == "Trick" then
        local now = os.time()
        Nodes.SEND_GAME_WARNING:FireClient(player, {
            Label = "TRICK!",
            Text = "The door pulls you in!",
            SubText = "Teleporting to the Trick Stage",
            Color = TRICK_COLOR,
            StartTime = now,
            EndTime = now + TRICK_WARNING_DURATION,
            UseOsTime = true,
            PersistAfterGameEnd = true
        })
    else
        warn(`[TrickOrTreat] unknown result {tostring(result)}`)
    end
end

Nodes.TRICK_OR_TREAT_RESULT:IgnoreClient()
Nodes.TRICK_OR_TREAT_RESULT:Connect(onResult)
