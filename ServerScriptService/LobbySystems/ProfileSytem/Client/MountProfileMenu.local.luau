local GroupService = game:GetService("GroupService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Profile = require(FusionPackage.Components.Menu.Profile)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewingUsername

Nodes.REGISTER_MENU:InvokeSelf("Profile", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Profile",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            table.insert(scope, function()
                viewingUsername = nil
            end)

            return scope:Profile({
                Username = viewingUsername
            })
        end
    end)
})

Nodes.VIEW_PROFILE:Connect(function(username: string)
    Actions.ViewProfile(username)
    viewingUsername = username
    Nodes.TOGGLE_MENU:FireSelf("Profile", true)
end)

Nodes.PROMPT_JOIN_GROUP:Connect(function()
    local success, result = pcall(GroupService.PromptJoinAsync, GroupService, Information.GroupId)
    if success then
        return result
    end
end)

scope:BindAction("ProfileEquipTitle", function(...)
    Nodes.EQUIP_TITLE:FireServer(...)
end)
scope:BindAction("ProfileUnequipTitle", function(...)
    Nodes.UNEQUIP_TITLE:FireServer(...)
end)

scope:BindAction("ProfileEquipBanner", function(...)
    Nodes.EQUIP_PROFILE_BANNER:FireServer(...)
end)
-- scope:BindAction("ProfileUnequipBanner", function(...)
-- Nodes.UNEQUIP_PROFILE_BANNER:FireServer(...) end)

scope:BindAction("ProfileAddUnitShowcase", function(...)
    Nodes.ADD_UNIT_SHOWCASE:FireServer(...)
end)
scope:BindAction("ProfileRemoveUnitShowcase", function(...)
    Nodes.REMOVE_UNIT_SHOWCASE:FireServer(...)
end)

scope:BindAction("ProfileAddTitleBadge", function(...)
    Nodes.ADD_PROFILE_BADGE:FireServer(...)
end)
scope:BindAction("ProfileRemoveTitleBadge", function(...)
    Nodes.REMOVE_PROFILE_BADGE:FireServer(...)
end)

scope:BindAction("ProfileEquipEmote", function(...)
    Nodes.SET_PROFILE_EMOTE:FireServer(...)
end)

scope:BindAction("PromptJoinGroup", function()
    Nodes.PROMPT_JOIN_GROUP:FireSelf()
end)
