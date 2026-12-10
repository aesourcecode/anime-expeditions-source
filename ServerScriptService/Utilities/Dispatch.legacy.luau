local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Maid = require("@packages/Maid")
local maids = {}

local parents = {
    Client = StarterPlayer.StarterPlayerScripts,
    StarterCharacter = StarterPlayer.StarterCharacterScripts,
    Assets = ReplicatedStorage.Assets,
    Cutscenes = ReplicatedStorage.Assets.Cutscenes,
    Shared = ReplicatedStorage.Shared,
    StarterGui = StarterGui,
    ReplicatedStorage = ReplicatedStorage,
    ReplicatedFirst = ReplicatedFirst,
    Workspace = game.Workspace,

    Units = ServerStorage.Assets.Units,
    Skins = ServerStorage.Assets.Skins
}

local function transfer(inst: Instance, parent: Instance, maid: Maid.Class)
    local initialParent = inst.Parent
    inst.Parent = parent

    if parent == parents.Client then
        for _, player in Players:GetPlayers() do
            local playerGui = player:FindFirstChild("PlayerGui")
            if not playerGui then
                continue
            end

            local copy = inst:Clone()
            copy.Parent = playerGui
            maid:GiveTask(copy)
        end
    end

    maid:GiveTask(function()
        inst.Parent = initialParent
    end)
end

local function transferDirectory(directory: Instance, parent: Instance)
    local maid = Maid.new()
    maids[directory] = maid

    for _, child in directory:GetChildren() do
        transfer(child, parent, maid)
    end

    maid:GiveTask(directory.ChildAdded:Connect(function(child: Instance)
        transfer(child, parent, maid)
    end))
end

local function handleDispatch(toDispatch: Instance)
    local destination = toDispatch:GetAttribute("Parent") or toDispatch.Name
    local parent = parents[destination]
    if parent then
        transferDirectory(toDispatch, parent)
    end
end

local function endDispatch(toEnd: Instance)
    if maids[toEnd] then
        maids[toEnd]:Destroy()
        maids[toEnd] = nil
    end
end

for _, inst in CollectionService:GetTagged("Dispatch") do
    handleDispatch(inst)
end

CollectionService:GetInstanceAddedSignal("Dispatch"):Connect(handleDispatch)
CollectionService:GetInstanceRemovedSignal("Dispatch"):Connect(endDispatch)
