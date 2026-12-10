local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
const Actions = require("@game/ReplicatedStorage/FusionPackage/Actions")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ExpeditionMap = require(FusionPackage.Components.Menu.ExpeditionMap)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("ExpeditionMap", isEnabled)

local function closeMenus()
    Nodes.TOGGLE_MENU:FireSelf("Play", false)
    Nodes.TOGGLE_MENU:FireSelf("ExpeditionMap", false)
end

scope:BindAction("ExpeditionRun_Create", function()
    Nodes.EXPEDITION_RUN_CREATE:FireServer()
end)
scope:BindAction("ExpeditionRun_ConfirmPath", function(path: { number })
    Nodes.EXPEDITION_RUN_CONFIRM_PATH:FireServer(path)
    closeMenus()
end)
scope:BindAction("ExpeditionRun_OpenPortal", function()
    Nodes.EXPEDITION_RUN_OPEN_PORTAL:FireServer()
    closeMenus()
end)
scope:BindAction("ExpeditionRun_Abandon", function()
    Nodes.EXPEDITION_RUN_ABANDON:FireServer()
end)

local isRequesting = false
const function requestSkillTree(nodeName: string, ...: any)
    if isRequesting then
        return
    end
    isRequesting = true
    const success, _reason, message = Actions.RequestNode(scope, nodeName, ...)
    isRequesting = false
    if success == false and message then
        Actions.SendNotification(message, "Warning")
    end
end

scope:BindAction("SkillTree_PurchaseNode", function(treeId: string, nodeId: string)
    task.spawn(requestSkillTree, "SKILL_TREE_PURCHASE_NODE", treeId, nodeId)
end)
scope:BindAction("SkillTree_SetNodeDisabled", function(treeId: string, nodeId: string, disabled: boolean)
    task.spawn(requestSkillTree, "SKILL_TREE_SET_NODE_DISABLED", treeId, nodeId, disabled)
end)
scope:BindAction("SkillTree_SetTreeDisabled", function(treeId: string, disabled: boolean)
    task.spawn(requestSkillTree, "SKILL_TREE_SET_TREE_DISABLED", treeId, disabled)
end)

scope:ScreenGui({
    Name = "ExpeditionMap",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(isEnabled) then
            return
        end

        return scope:ExpeditionMap({
            OnClose = function()
                Nodes.TOGGLE_MENU:FireSelf("ExpeditionMap", false)
            end
        })
    end)
})
