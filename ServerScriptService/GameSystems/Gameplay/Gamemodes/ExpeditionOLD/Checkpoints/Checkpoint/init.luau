local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseNode = require(script.Parent.BaseNode)
local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local CheckpointPlayerShop = require(script.CheckpointPlayerShop)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)

local Checkpoint = setmetatable({}, { __index = BaseNode })
Checkpoint.__index = Checkpoint

export type Class = BaseNode.Class

function Checkpoint.new(gameClass: BaseNode.Game): Class
    return setmetatable(BaseNode.new(gameClass, script.Name) :: any, Checkpoint) :: Class
end

function Checkpoint.Reset(self: Class)
    self.Maid.LoadNPCsDelay = nil
    self:SetAllUnitsRelocatable(false)
    self:UnloadNPCs()
    self:DestroyShop()
end

function Checkpoint.SetupShop(self: Class)
    for _, player in self.GameClass:GetPlayers() do
        local key = `PlayerShop_{player.UserId}`
        if self.Maid[key] then
            self.Maid[key]:ResetRefreshes("Payload")
            self.Maid[key]:RestockShop()
            continue
        end
        self:SetupPlayerShop(player)
    end

    local function updatePrices()
        for _, player in self.GameClass:GetPlayers() do
            local key = `PlayerShop_{player.UserId}`
            if self.Maid[key] then
                self.Maid[key]:UpdateShopPrices()
            end
        end
    end

    self.Maid.CardApplied = self.GameClass.GameUpgrades.CardApplied:Connect(updatePrices)
    self.Maid.BonusApplied = self.GameClass.GameUpgrades.BonusApplied:Connect(updatePrices)

    -- Handle players who join while the checkpoint is active
    self.Maid.PlayerShopConnection = self.GameClass.GamePlayerAdded:Connect(function(gamePlayer)
        self:SetupPlayerShop(gamePlayer.Player)
    end)
end

function Checkpoint.DestroyShop(self: Class)
    self.Maid.PlayerShopConnection = nil
    self.Maid.CardApplied = nil
    self.Maid.BonusApplied = nil
    for _, player in self.GameClass:GetPlayers() do
        self.Maid[`PlayerShop_{player.UserId}`] = nil
    end
end

function Checkpoint.SetupPlayerShop(self: Class, player: Player)
    local key = `PlayerShop_{player.UserId}`
    if self.Maid[key] then
        return
    end

    local playerShop: CheckpointPlayerShop.Class = CheckpointPlayerShop.new(self.GameClass, player)
    self.Maid[key] = playerShop
    playerShop:RestockShop(player)
end

function Checkpoint.LoadNPCs(self: Class)
    if self.Maid.NPCs then -- make sure it's not being loaded twice
        return
    end
    local npcMaid = Maid.new()

    self.Maid.NPCs = npcMaid

    local checkpointShopNPC = NPCClass.new("ExpeditionCheckpointShop", {
        Name = "Ramen Guy",
        Gradient = Information.Gradients.Gold,
        Unit = "Ichiraku",
        CFrame = CFrame.new(),
        ExtraData = {
            Source = "Expeditions",
            SectionName = "Checkpoint",
            PartName = "CheckpointShop"
        }
    })
    checkpointShopNPC:AddSubText({
        Text = "Checkpoint Shop",
        Icon = Information.Images.Icons_26px.Coins
    })
    checkpointShopNPC:Initialize()
    npcMaid:GiveTask(checkpointShopNPC)

    if self.GameClass.NodeState == "AwaitingSelection" then
        checkpointShopNPC:SetActions({
            {
                Action = "Expedition_PromptCheckpointShop",
                Arguments = {}
            }
        })
    end

    npcMaid:GiveTask(self.GameClass.PayloadStopped:Once(function()
        checkpointShopNPC:SetActions({
            {
                Action = "Expedition_PromptCheckpointShop",
                Arguments = {}
            }
        })
    end))

    local index = 1
    for helperId, helperInfo in self.GameClass:GetHelpers() or {} do
        local unitInfo = Information:GetAsset(helperInfo.Asset)
        local gradient = Information.Gradients[unitInfo.Rarity] or Information.Gradients.BrightBlue

        local npc = NPCClass.new("ExpeditionHelper" .. helperId, {
            Id = helperId,
            Name = unitInfo.DisplayName,
            Gradient = gradient,
            Unit = helperInfo.Asset,
            CFrame = CFrame.new(),
            Dialog = require(script.ShopDialogue),
            ExtraData = {
                Source = "Expeditions",
                SectionName = "Checkpoint",
                PartName = `UnitHire{index}`
            }
        })
        npc:AddSubText({
            Text = "Hireable Unit",
            Icon = Information.Images.Icons_26px.Friend
        })

        local dialogs = {
            "Looking a little short-handed out there. I could tag along if you need help.",
            "You're going to want someone like me on your side before this gets ugly.",
            "I'm available, say the word and I'm with you.",
            "I don't usually do expeditions, but I'll make an exception for you.",
            "I've been watching your progress. I think we'll make a good team.",
            "Got room for one more on your expedition?",
            "I've been at this checkpoint for too long, what do you say?",
            "Let me be part of your expedition, please!",
            "I didn't come all the way to this checkpoint just to stay here!",
            "Say the word, and I'm in!"
        }

        npc:SetDialogue({
            Dialogue = dialogs[math.random(1, #dialogs)],
            Choices = {
                {
                    Choice = "Hire",
                    Price = helperInfo.Price,
                    Currency = "Yen",
                    Color = Information.Gradients.Green,
                    Actions = {
                        {
                            Action = "SendGameRequest",
                            Arguments = { "HireUnit", helperId }
                        }
                    }
                }
            }
        })
        npc:Initialize()
        npcMaid[`{helperId}`] = npc
        index += 1
    end

    -- local npcLocations = self.GameClass.MapData.NPCLocations or {} for partName,
    -- npcData in npcLocations do local npc = NPCClass.new("ExpeditionExtraNPC"..partName,
    -- npcData) npc:Initialize() npcMaid:GiveTask(npc) end
end

function Checkpoint.RefreshHelperPricing(self: Class)
    local npcMaid = self.Maid.NPCs
    if not npcMaid then
        return
    end

    for helperId, helperInfo in self.GameClass:GetHelpers() or {} do
        local npc = npcMaid[helperId]
        if not npc then
            continue
        end
        npc.Replica:Set({ "Dialogue", "Choices", 1, "Price" }, helperInfo.Price)
    end
end

function Checkpoint.DestroyNPC(self: Class, npcId: string)
    local npcMaid = self.Maid.NPCs
    if not npcMaid then
        return
    end
    local npc = npcMaid[npcId]
    if npc then
        npc:Destroy()
    end
    npcMaid[npcId] = nil
end

function Checkpoint.UnloadNPCs(self: Class)
    self.Maid.NPCs = nil
end

function Checkpoint.LoadNode(self: Class, deferNPCs: boolean?)
    self:SetAllUnitsRelocatable(true)
    self.GameClass:UpdateHelpers()

    -- spawn basically instantly, creates a thread though so no yielding
    if not deferNPCs then
        self.Maid.LoadNPCsDelay = self:Delay(0, function()
            self:LoadNPCs()
        end)
    end

    local success, err = pcall(function()
        self:SetupShop()
    end)
    if not success then
        warn("Checkpoint SetupShop failed:", err)
    end
end

function Checkpoint.OnNodeArrived(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass
    gameClass.NodeArrived:Fire(script.Name)
    gameClass:SetPayloadSpeed(0)
    gameClass:SetStatus(script.Name)

    self.Maid.LoadNPCsDelay = self:Delay(0, function()
        self:LoadNPCs()
    end)
end

function Checkpoint.OnPayloadStopped(self: Class, sectionCF: CFrame)
    self.GameClass.NodeState = "AwaitingSelection"
end

function Checkpoint.WaitForNodeCompleted(self: Class)
    local gameClass = self.GameClass
    if not self:WaitForSignal(gameClass.NodeCompleted) then
        return
    end

    self:UnloadNPCs()
    self:DestroyShop()
    self:SetAllUnitsRelocatable(false)
end

function Checkpoint.OnNodeReached(self: Class)
    if self.GameClass.NodeState == "AwaitingSelection" then
        return
    end

    self:ChangeSpawningPaths()

    local gameClass = self.GameClass
    gameClass:SetPayloadSpeed(ExpeditionsInfo.FastPayloadSpeed)
    gameClass:SetPaused(true)

    gameClass.MapClass:SetPendingSection("Checkpoint")

    self:LoadNode(true)
    self:WaitForNodeCompleted()
end

return Checkpoint
