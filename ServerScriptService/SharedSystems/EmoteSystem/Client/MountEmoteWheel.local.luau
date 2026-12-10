local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    EmoteWheelPrompt = require(FusionPackage.Components.Prompts.EmoteWheel)
}

local scope = scoped(Fusion, State, Components)
local preferredInput = scope:PreferredInput()
local currentPromptScope

Nodes.EMOTE_SCREEN_GUI:Set(scope:ScreenGui({ Name = "EmoteScreen" }))

local function toggleEmoteWheel()
    if currentPromptScope then
        currentPromptScope:doCleanup()
        currentPromptScope = nil
    else
        currentPromptScope = scope:EmoteWheelPrompt({
            OnSelect = function(slotIndex: number)
                Nodes.EMOTE_PLAY_FROM_INDEX:FireServer(slotIndex)
            end
        })
        table.insert(currentPromptScope, function()
            currentPromptScope = nil
        end)
    end
end
scope:BindAction("ToggleEmoteWheel", toggleEmoteWheel)
Nodes.BIND_INPUT_BEGAN:InvokeSelf("ToggleEmoteWheel", toggleEmoteWheel)

scope:BindAction("EquipEmote", function(...)
    Nodes.EMOTE_EQUIP:FireServer(...)
end)
scope:BindAction("UnequipEmote", function(...)
    Nodes.EMOTE_UNEQUIP:FireServer(...)
end)
scope:BindAction("UnequipEmoteFromSlotIndex", function(...)
    Nodes.EMOTE_UNEQUIP_FROM_SLOT_INDEX:FireServer(...)
end)

-- Add TopBar button/dropdown
scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        if use(preferredInput) == Enum.PreferredInput.Touch then
            table.insert(scope, Actions.AddTopBarDropdownAction("ToggleEmoteWheel", Actions.ToggleEmoteWheel))
        end
    end))
    :onChange(function() end)
