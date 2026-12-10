local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped
local peek = Fusion.peek

local scope = scoped(Fusion, State)
local interactedShopPart = scope:GetState("ExpeditionShopPart")
local maid = Maid.new()

local function setupPart(part: BasePart, tag: string)
    if not part:IsA("BasePart") then
        return
    end

    local instanceMaid = Maid.new()
    maid[part] = instanceMaid

    local info = Information.Expeditions:GetBuildingInfo(tag)

    part:SetAttribute("ActionText", "Interact")
    part:SetAttribute("ObjectText", info and info.Name or tag)
    part:SetAttribute("Gradient", Information.Gradients[tag])

    instanceMaid:GiveTask(Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(part, function()
        if tag == "ExpeditionGamemode" then
            Nodes.TEST_EXPEDITION:FireServer()
            return
        end

        Nodes.EXPEDITION_OPEN_BUILDING_MENU:FireSelf(tag)
    end))
end

local function cleanupShopPart(part: BasePart)
    part:RemoveTag("Interactable")
    maid[part] = nil

    if peek(interactedShopPart) == part then
        interactedShopPart:set(nil)
    end
end

for _, tag in
    {
        "ExpeditionCenter",
        "ExpeditionShop",
        "GoldMine",
        "ResourceDrill",
        "ResearchLab",
        "TrainingGrounds",
        "Armory",
        "QuestBoard",
        "ExpeditionGamemode"
    }
do
    for _, tagged in CollectionService:GetTagged(tag) do
        setupPart(tagged, tag)
    end
    CollectionService:GetInstanceAddedSignal(tag):Connect(function(tagged)
        setupPart(tagged, tag)
    end)
end
