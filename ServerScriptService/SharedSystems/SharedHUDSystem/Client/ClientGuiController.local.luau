local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped
local peek = Fusion.peek

local scope = scoped(Fusion, State)
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui
local disableHUDStack = {}

local hiddenGui = {}
local registeredMenus = {}

const HUD_NODES = {
    TOGGLE_BOTTOM_HUD = true,
    TOGGLE_LEFT_HUD = true,
    TOGGLE_RIGHT_HUD = true,
    TOGGLE_GAME_HUD = true,

    TOGGLE_INTERACTIONS = true,
    TOGGLE_PROXIMITY_PROMPTS = true,
    TOGGLE_TELEPORT_ICONS = true,
    TOGGLE_NPC_OVERHEAD = true,
    TOGGLE_PLAYER_OVERHEAD = true,
    TOGGLE_TOP_BAR = true,

    -- Mobile
    TOGGLE_MOBILE_SPRINT = true,
    TOGGLE_MOBILE_DASH = true
}
const MENU_HIDE_HUD = {
    Play = true,
    Events = true,
    EventMenu = true,
    ExpeditionShop = true,
    ExpeditionUpgrades = true,
    LevelMilestones = true,
    Fishing = true,

    TraitReroll = true,
    StatReroll = true,
    Evolve = true,
    AvatarEditor = true
}

local function updateHUDVisibility()
    local activeMenu = peek(Shared.ActiveMenu)
    local isEnabled = MENU_HIDE_HUD[activeMenu] ~= true and not next(disableHUDStack)

    for nodeName in HUD_NODES do
        Nodes[nodeName]:InvokeSelf(isEnabled)
    end
end

local function hideHUD()
    local id = HttpService:GenerateGUID()
    disableHUDStack[id] = true
    updateHUDVisibility()

    return function()
        if disableHUDStack[id] then
            disableHUDStack[id] = nil
            updateHUDVisibility()
        end
    end
end

local function toggleMenu(menu: string, state: boolean?)
    Nodes.TOGGLE_MENU:FireSelf(menu, state)
end

local function hideGui(blacklist: { string }?, forceList: { string }?)
    local blacklist = blacklist or {}
    local forceList = forceList or {}

    for _, child in playerGui:GetChildren() do
        if not child:IsA("ScreenGui") or not child.Enabled then
            continue
        end
        if child:HasTag("AlwaysEnabled") and not table.find(forceList, child.Name) then
            continue
        end
        if table.find(blacklist, child.Name) then
            continue
        end

        child.Enabled = false
        hiddenGui[child] = true
    end
    -- for _, child in workspace.CurrentCamera:GetChildren() do if child.Name ~=
    -- "ViewportGui" then continue end

    --  local surfaceGui = child:FindFirstChildOfClass("SurfaceGui") if not surfaceGui
    --  then continue end

    --  surfaceGui.Enabled = false hiddenGui[surfaceGui] = true end
end
local function showGui()
    for screenGui in hiddenGui do
        screenGui.Enabled = true
    end
    table.clear(hiddenGui)
end

local function registerMenu(menuName: string, isEnabled: Fusion.Value<boolean?>, onToggle: ((visible: boolean) -> ())?)
    local shouldEnable = peek(isEnabled)

    local function toggleMenu(visible: boolean)
        if peek(isEnabled) ~= visible then
            if visible and Nodes.UNIT_SPECTATE_INDEX:Get() then
                Nodes.UNIT_SPECTATE_EXIT:FireSelf()
            end
            if onToggle then
                onToggle(visible)
            end
            if shouldEnable ~= visible then
                return
            end
        end
        isEnabled:set(visible)
    end

    Nodes.TOGGLE_MENU:Connect(function(toToggle: string, visible: boolean?)
        if toToggle == menuName then
            if visible == nil then
                visible = not peek(isEnabled)
            end
            if menuName == "AvatarEditor" and peek(Shared.IsInGame) then
                visible = false
            end
            -- Force close menus in certain scenarios
            if
                peek(Shared.IsInAFKChamber)
                or peek(Shared.IsDead)
                or Nodes.CUTSCENE_ACTIVE:Get()
                or Nodes.FISHING_IS_REELING:InvokeSelf()
            then
                visible = false
            end

            shouldEnable = visible
            toggleMenu(visible)
        elseif visible ~= false then
            shouldEnable = false
            isEnabled:set(false)
        end
    end)

    Nodes.CLOSE_ALL_MENUS:Connect(function()
        shouldEnable = false
        isEnabled:set(false)
    end)

    -- Track current active menu
    scope:Observer(isEnabled):onChange(function()
        if peek(isEnabled) then
            Shared.ActiveMenu:set(menuName)
        elseif peek(Shared.ActiveMenu) == menuName then
            Shared.ActiveMenu:set(nil)
        end
    end)

    registeredMenus[menuName] = true
end

local function getActiveMenu()
    return peek(Shared.ActiveMenu)
end

local function isMenu(menuName: string, yield: boolean?): boolean
    if yield and registeredMenus[menuName] == nil then
        local elapsed = 0
        repeat
            elapsed += task.wait(0.5)
        until registeredMenus[menuName] ~= nil or elapsed >= 5
    end
    return registeredMenus[menuName] ~= nil
end

Nodes.GET_ACTIVE_MENU:Connect(getActiveMenu)
Nodes.REGISTER_MENU:Connect(registerMenu)
Nodes.HIDE_HUD:Connect(hideHUD)
Nodes.HIDE_GUI:Connect(hideGui)
Nodes.SHOW_GUI:Connect(showGui)
Nodes.IS_MENU:Connect(isMenu)

scope:BindAction("ToggleMenu", toggleMenu)
scope:BindAction("HideHUD", hideHUD)
scope:BindAction("HideGui", hideGui)
scope:BindAction("ShowGui", function()
    Nodes.SHOW_GUI:FireSelf()
end)

scope:Observer(Shared.ActiveMenu):onChange(updateHUDVisibility)

scope:Observer(Shared.IsInGame):onChange(function()
    if peek(Shared.IsInGame) then
        Nodes.CLOSE_ALL_MENUS:FireSelf()
    end
end)
