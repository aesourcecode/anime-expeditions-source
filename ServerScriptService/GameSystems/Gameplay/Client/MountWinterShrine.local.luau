-- Winter shrine menu. The shrine's prompt has no server action; triggering it opens this
-- menu.
local CollectionService = game:GetService("CollectionService")
local Maid = require("@packages/Maid")
local Nodes = require("@game/ReplicatedStorage/Nodes")
local Rules = require("@game/ReplicatedStorage/Shared/WinterRules")
local Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require("@game/ReplicatedStorage/FusionPackage/Components/Base/ScreenGui"),
    ShrineMenu = require("@game/ReplicatedStorage/FusionPackage/Components/Gamemodes/WinterGamemode/ShrineMenu")
}

const GAMEMODE = "WinterGamemode"
const MENU = "WinterShrine"
const INTERACTABLE_TAG = "Interactable"

local scope: any = scoped(Fusion, State, Components)
local maid = Maid.new()
local isEnabled = scope:Value(false)
local currentGamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
local isVoting = scope:KeyOf(Dependencies.GameState, "Shrine", "IsVoting")
local isCleared = scope:KeyOf(Dependencies.GameState, "Shrine", "IsCleared")
Nodes.REGISTER_MENU:InvokeSelf(MENU, isEnabled)

local function close()
    Nodes.TOGGLE_MENU:FireSelf(MENU, false)
end

scope:ScreenGui({
    Name = "WinterShrine",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: any)
        if not use(isEnabled) or use(currentGamemode) ~= GAMEMODE then
            return nil
        end

        return scope:ShrineMenu({
            OnClose = close
        })
    end)
})

-- The shrine model's prompt part, as WinterGamemode:AddInteractable tags it
local function isShrinePart(instance: Instance): boolean
    local model = instance:FindFirstAncestor(Rules.Shrine.Model)
    return instance:IsA("BasePart") and model ~= nil and model.Parent ~= nil and model.Parent.Name == Rules.MarkerFolder
end

local function watch(instance: Instance)
    if not isShrinePart(instance) then
        return
    end
    maid[instance] = Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(instance, function()
        if peek(currentGamemode) == GAMEMODE and not peek(isVoting) and not peek(isCleared) then
            Nodes.TOGGLE_MENU:FireSelf(MENU, true)
        end
    end)
end

for _, instance in CollectionService:GetTagged(INTERACTABLE_TAG) do
    watch(instance)
end
CollectionService:GetInstanceAddedSignal(INTERACTABLE_TAG):Connect(watch)
CollectionService:GetInstanceRemovedSignal(INTERACTABLE_TAG):Connect(function(instance: Instance)
    maid[instance] = nil
end)

-- The leave vote shows in Notifications; close the menu so it doesn't sit over the vote
scope:Observer(isVoting):onChange(function()
    if peek(isVoting) then
        close()
    end
end)
scope:Observer(isCleared):onChange(function()
    if peek(isCleared) then
        close()
    end
end)
scope:Observer(currentGamemode):onChange(function()
    isEnabled:set(false)
end)
