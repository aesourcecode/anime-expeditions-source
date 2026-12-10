-- Studio-only: mounts HUD.UnitDialogue over the live HUD for screenshots. A scenario
-- clones this into Ricky's PlayerGui; change the Unit/Text/Mode/Progress attributes from
-- the server to switch lines.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

const OWNER_USER_ID = 1148018991

local player = Players.LocalPlayer
if not RunService:IsStudio() or player.UserId ~= OWNER_USER_ID then
    script:Destroy()
    return
end

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion") :: any
local State = require(FusionPackage.State) :: any
local UnitDialogue = require(FusionPackage.Components.HUD.UnitDialogue) :: any

local scope = Fusion.scoped(Fusion, State)
local function attribute(name: string, default: any)
    local value = scope:Value(script:GetAttribute(name) or default)
    table.insert(
        scope,
        script:GetAttributeChangedSignal(name):Connect(function()
            value:set(script:GetAttribute(name) or default)
        end)
    )
    return value
end

local gui = scope:New "ScreenGui" {
    Name = "ClaudeUnitDialogueProbe",
    DisplayOrder = 6000,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = player:WaitForChild("PlayerGui")
}
UnitDialogue(scope, {
    Unit = attribute("Unit", "Goku"),
    Text = attribute("Text", "Pick me from your <b>hotbar</b>, then drop me near the path!"),
    Mode = attribute("Mode", "Action"),
    Progress = attribute("Progress", 1),
    Side = attribute("Side", "Right"),
    Lowered = attribute("Lowered", false)
}).Parent =
    gui

-- HideLive: hides the live corner dialogue and the in-match steps card while the preview
-- shows.
local liveDialogue = player.PlayerGui:FindFirstChild("UnitDialogue")
if script:GetAttribute("HideLive") then
    if liveDialogue then
        (liveDialogue :: ScreenGui).Enabled = false
    end
    table.insert(
        scope,
        RunService.RenderStepped:Connect(function()
            local guide = player.PlayerGui:FindFirstChild("FirstMatchGuide")
            local card = guide and guide:FindFirstChild("Instruction", true)
            if card and card:IsA("GuiObject") and card.Visible then
                card.Visible = false
            end
        end)
    )
end

local message = player.PlayerGui:FindFirstChild("Message")
local messageWasEnabled = message and (message :: ScreenGui).Enabled
if message and script:GetAttribute("HideMessages") then
    (message :: ScreenGui).Enabled = false
end

-- A server-side Destroy kills this script before it can clean up, so set the Remove
-- attribute first.
local cleaned = false
local function cleanup()
    if cleaned then
        return
    end
    cleaned = true
    if liveDialogue and script:GetAttribute("HideLive") then
        (liveDialogue :: ScreenGui).Enabled = true
    end
    if message and messageWasEnabled ~= nil then
        (message :: ScreenGui).Enabled = messageWasEnabled
    end
    scope:doCleanup()
end
script.Destroying:Connect(cleanup)
script:GetAttributeChangedSignal("Remove"):Connect(cleanup)
