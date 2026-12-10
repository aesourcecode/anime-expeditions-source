local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local INPUT_UPDATE_RATE = 15
local IDLE_REPORT_RATE = 30

local LastLocalInput = os.clock()
local LastInputSent = -INPUT_UPDATE_RATE

local function SendIdleReport(force: boolean?)
    local now = os.clock()
    if not force and now - LastInputSent < INPUT_UPDATE_RATE then
        return
    end

    LastInputSent = now
    Nodes.AUTO_REJOIN_INPUT:FireServer(now - LastLocalInput)
end

local function NoteInput()
    LastLocalInput = os.clock()
    SendIdleReport(true)
end

SendIdleReport(true)
UserInputService.InputBegan:Connect(NoteInput)

task.spawn(function()
    while true do
        task.wait(IDLE_REPORT_RATE)
        SendIdleReport(true)
    end
end)
