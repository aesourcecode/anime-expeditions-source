local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    PlayerList = require(FusionPackage.Components.HUD.PlayerList)
}
local scope = scoped(Fusion, State, Components)
local isEnabled = scope:GetState("TopBarEnabled", true)

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
scope:ScreenGui({
    Name = "PlayerList",
    DisplayOrder = 9999,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:PlayerList({})
        end
    end)
})

scope:BindAction("PlayerList_AddFriend", function(player: Player)
    StarterGui:SetCore("PromptSendFriendRequest", player)
end)
scope:BindAction("PlayerList_RemoveFriend", function(player: Player)
    StarterGui:SetCore("PromptUnfriend", player)
end)
scope:BindAction("PlayerList_Block", function(player: Player)
    StarterGui:SetCore("PromptBlockPlayer", player)
end)
scope:BindAction("PlayerList_Unblock", function(player: Player)
    StarterGui:SetCore("PromptUnblockPlayer", player)
end)
scope:BindAction("PlayerList_ViewAvatar", function(player: Player)
    GuiService:InspectPlayerFromUserId(player.UserId)
end)

scope:BindAction("PlayerList_ViewProfile", function(player: Player)
    Nodes.VIEW_PROFILE:FireSelf(player.Name)
end)
scope:BindAction("PlayerList_InviteParty", Actions.PartyInvitePlayer)
scope:BindAction("PlayerList_KickParty", Actions.PartyRemovePlayer)
