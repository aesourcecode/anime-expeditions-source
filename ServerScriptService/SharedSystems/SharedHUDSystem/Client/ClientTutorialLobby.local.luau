local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CutsceneUtil = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CutsceneUtil"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local peek = Fusion.peek

const PAN_TIME = 3.5
const PAN_START = CFrame.new(0, 28, 60)

-- Client side of the lobby tutorial steps: the summon room camera pan, guided navigation
-- and the inventory tour acks. The server decides every step; this only reports UI state.
local localPlayer = Players.LocalPlayer
local scope = Fusion.scoped(Fusion)
local awaitingAck: string? = nil
-- What the current step needs on screen, so closing its menu can be undone.
local guidance: { [string]: any }? = nil
local isMenuMissing = false

const MENU_CHECK_DELAY = 0.3

local function checkAck()
    local ack = awaitingAck
    if not ack then
        return
    end
    local menu = peek(Shared.ActiveMenu)
    if (ack == "UnitsOpened" and menu == "UnitInventory") or (ack == "UnitsClosed" and menu ~= "UnitInventory") then
        awaitingAck = nil
        Nodes.TUTORIAL_ACKNOWLEDGE:FireServer(ack)
    end
end

local function applyGuidance()
    if not guidance then
        return
    end
    if guidance.Navigation == "SummonBanner" then
        -- The player is already in the summon room, so skip Navigation_SummonBanner's
        -- area teleport wait.
        Shared.UINavigation:set("SummonBanner")
        Actions.ViewSummonBanner(table.unpack(guidance.Arguments or {}))
    elseif guidance.Navigation then
        Actions.StartUINavigation(guidance.Navigation, table.unpack(guidance.Arguments or {}))
    else
        Nodes.TOGGLE_MENU:FireSelf(guidance.Menu, true)
    end
    if guidance.SelectUnit then
        Nodes.SELECT_SLOT_FROM_UNIT_ID:FireSelf(guidance.SelectUnit)
    end
end

local function setMenuMissing(missing: boolean)
    if isMenuMissing == missing then
        return
    end
    isMenuMissing = missing
    Shared.TutorialReopenMenu:set(if missing and guidance then guidance.Menu else nil)
    Nodes.TUTORIAL_ACKNOWLEDGE:FireServer(if missing then "MenuClosed" else "MenuOpened")
end

local function checkMenu()
    if not guidance then
        return
    end
    local missing = peek(Shared.ActiveMenu) ~= guidance.Menu
    local reopened = isMenuMissing and not missing
    setMenuMissing(missing)
    if reopened then
        applyGuidance()
    end
end

local function setGuidance(newGuidance: { [string]: any }?)
    if not newGuidance and not guidance then
        return
    end
    guidance = newGuidance
    isMenuMissing = false
    Shared.TutorialReopenMenu:set(nil)
    if guidance then
        applyGuidance()
        task.delay(MENU_CHECK_DELAY, checkMenu)
    end
end

-- Sweeps down onto the player's own camera (same direction, zoom and focus), so handing
-- it back doesn't jump.
local function panCamera()
    local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
    local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
    local camera = workspace.CurrentCamera
    if not root or not camera or camera.CameraType ~= Enum.CameraType.Custom then
        return
    end

    local lookVector = camera.CFrame.LookVector
    local zoom = (camera.CFrame.Position - camera.Focus.Position).Magnitude
    local focusOffset = camera.Focus.Position - root.Position
    local function gameplayCFrame(): CFrame
        local focus = root.Position + focusOffset
        return CFrame.lookAlong(focus - lookVector * zoom, lookVector)
    end

    local restoreInput = Actions.DisableCameraInput()
    camera.CameraType = Enum.CameraType.Scriptable
    camera.CFrame = CFrame.lookAt((root.CFrame * PAN_START).Position, root.Position + focusOffset)
    CutsceneUtil.EaseCamera(camera, gameplayCFrame, PAN_TIME)
    camera.CameraType = Enum.CameraType.Custom
    if restoreInput then
        restoreInput()
    end
end

Nodes.TUTORIAL_LOBBY_STATE:Connect(function(state: unknown)
    if typeof(state) ~= "table" then
        return
    end
    awaitingAck = state.AwaitAck
    setGuidance(state.Guidance)
    if state.Ended then
        local navigation = peek(Shared.UINavigation)
        if navigation == "SummonBanner" or navigation == "FeedUnit" or navigation == "EnterGamemode" then
            Shared.UINavigation:set(nil)
        end
        return
    end
    if state.Pan then
        task.spawn(panCamera)
    end
    checkAck()
end)

-- The glowing menu button brings the step back, not just the menu.
Shared.Scope:BindAction("ReopenTutorialMenu", function()
    setMenuMissing(false)
    applyGuidance()
end)

scope:Observer(Shared.ActiveMenu):onChange(function()
    checkAck()
    task.delay(MENU_CHECK_DELAY, checkMenu)
end)

-- Steps sent before the menus are mounted would be lost, so the server waits for this on
-- a rejoin.
task.spawn(function()
    for _, menu in { "Summon", "UnitInventory", "ItemInventory" } do
        Nodes.IS_MENU:InvokeSelf(menu, true)
    end
    Nodes.TUTORIAL_ACKNOWLEDGE:FireServer("LobbyReady")
end)
