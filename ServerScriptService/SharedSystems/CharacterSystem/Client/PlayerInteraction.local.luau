local PlayerService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local maid = Maid.new()
local localPlayer = PlayerService.LocalPlayer

local function applyCharacterAttributes(character: Model)
    character:AddTag("HighlightOnHover")
    character:AddTag("Hoverable")
    character:SetAttribute("MaxInteractionDistance", 200)
end

local function addPlayer(player: Player)
    local playerMaid = Maid.new()
    maid[player] = playerMaid

    local function setupCharacter(character: Model)
        local lastClick = -math.huge
        local doubleClickTime = 0.4

        applyCharacterAttributes(character)

        -- when streamed in and out again, this breaks completely leaving users
        -- uninteractable
        playerMaid:GiveTask(character.AncestryChanged:Connect(function()
            if character:IsDescendantOf(workspace) then
                applyCharacterAttributes(character)
            end
        end))

        playerMaid:GiveTask(Nodes.ADD_CLICK_CALLBACK:InvokeSelf(character, function()
            if character:HasTag("ModelHidden") then
                return
            end

            local now = os.clock()
            local delta = now - lastClick
            lastClick = now

            if delta <= doubleClickTime then
                Nodes.VIEW_PROFILE:FireSelf(player.Name)
            end
        end))
    end
    if player.Character then
        setupCharacter(player.Character)
    end
    playerMaid:GiveTask(player.CharacterAdded:Connect(setupCharacter))
end

local function removePlayer(player: Player)
    maid[player] = nil
end

for _, player in PlayerService:GetPlayers() do
    if player == localPlayer then
        continue
    end
    task.spawn(addPlayer, player)
end

PlayerService.PlayerAdded:Connect(addPlayer)
PlayerService.PlayerRemoving:Connect(removePlayer)
