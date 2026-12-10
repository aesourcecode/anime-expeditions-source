local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    LobbyMusic = require(FusionPackage.Components.Menu.LobbyMusic)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("LobbyMusic", isEnabled)

scope:ScreenGui({
    Name = "LobbyMusic",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:LobbyMusic({
                OnClose = function()
                    Actions.ToggleMenu("LobbyMusic", false)
                end
            })
        end
    end)
})

-- // Actions
scope:BindAction("LobbyMusic_Equip", function(musicName: string)
    Nodes.CLIENT_EQUIP_LOBBY_MUSIC:FireServer(musicName)
end)

-- Lobby Music
scope:Observer(Shared.IsInGame):onBind(function()
    local isInGame = peek(Shared.IsInGame)
    if isInGame then
        Nodes.TOP_BAR_REMOVE_DROPDOWN_ACTION:InvokeSelf("ToggleLobbyMusic")
    else
        Nodes.TOP_BAR_ADD_DROPDOWN_ACTION:InvokeSelf("ToggleLobbyMusic")
    end
end)
