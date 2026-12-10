local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)

local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
const NPC_UNIT = "Sugar"

local npc = NPCClass.new("TournamentShop", {
    Name = Information:GetAssetDisplayName(NPC_UNIT),
    Gradient = Information.Gradients.Gold,
    Unit = NPC_UNIT,
    Dialogue = require(script.Dialogue)
})

npc:AddSubText({
    Text = "Tournament Shop",
    Icon = Information.Images.Icons_26px.Coins
})
npc:SetShop({
    DataKey = "TournamentShop",
    Gradient = Information.Gradients.Gold,
    Replicates = true,
    Shops = Information.Shops.TournamentShop
})
npc:SetCFrame(workspace.NPCZones.TournamentShopNPC.CFrame)
npc:Initialize()
