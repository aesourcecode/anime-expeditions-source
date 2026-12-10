-- // Services
local PlayersService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Folders
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- // Modules
local Maid = require("@packages/Maid")
local Signals = require("@packages/Signal")
local TimeManager = require(Shared:WaitForChild("TimeManager"))

local ActiveCutscenes = {}
local Cutscene = {}
Cutscene.__index = Cutscene

-- // Types
export type Class = typeof(setmetatable(
    {} :: {
        IsPlaying: boolean,
        CanSkip: boolean,

        Progress: number,
        EffectsFolder: Folder,
        Player: Player,
        Camera: Camera,

        PlaybackSpeed: number,
        ExtraData: {},

        Maid: Maid.Class,
        TimeManager: TimeManager.Class,

        Ended: Signals.Signal<>,
        Destroyed: Signals.Signal<>,
        ProgressChanged: Signals.Signal<number>
    },
    Cutscene
))

export type CutsceneParams = {
    EffectsFolder: any?,
    Player: Player?,
    Camera: Camera?,

    ExtraData: {},
    PlaybackSpeed: number?,
    CanSkip: boolean?
}

function Cutscene.New(params: CutsceneParams): Class
    local self = setmetatable({
        IsPlaying = false,
        CanSkip = params.CanSkip or false,
        Progress = 0,

        EffectsFolder = params.EffectsFolder or game.Workspace.CurrentCamera,
        Player = params.Player or PlayersService.LocalPlayer,
        Camera = params.Camera or game.Workspace.CurrentCamera,

        PlaybackSpeed = params.PlaybackSpeed or 1,
        ExtraData = params.ExtraData or {},

        Maid = Maid.new(),
        TimeManager = TimeManager.new(1),

        -- Signals
        Ended = Signals.new(),
        Destroyed = Signals.new(),
        ProgressChanged = Signals.new()
    }, Cutscene)

    self.TimeManager:SetSpeed(self.PlaybackSpeed)
    table.insert(ActiveCutscenes, self)

    self.Maid:Add(function()
        local index = table.find(ActiveCutscenes, self)
        if index then
            table.remove(ActiveCutscenes, index)
        end
    end)

    return self
end

function Cutscene.YieldUntilNextStep(self: Class, maxTime: number?, minTime: number?): ()
    local progress = self.Progress
    local startTime = self.TimeManager.Time

    while task.wait() do
        if minTime and self.TimeManager.Time - startTime < minTime then
            progress = self.Progress
            continue
        end

        if maxTime and self.TimeManager.Time - startTime >= maxTime then
            break
        end

        if progress ~= self.Progress then
            break
        end
    end
end

function Cutscene.IsQueueFree(self: Class): boolean
    for _, cutscene in ActiveCutscenes do
        if cutscene.IsPlaying then
            return false
        end
    end

    return true
end

function Cutscene.Start(self: Class, thread: thread): boolean
    if not self:IsQueueFree() then
        warn("Unable to start cutscene because other cutscene already playing!")
        return false
    end

    self.IsPlaying = true
    self.Maid.MainThread = task.spawn(self.Animation, self)
    return true
end

function Cutscene.Animation(self: Class)
    warn("Animation function is empty!")
    self:Destroy()
end

function Cutscene.Pause(self: Class)
    self.TimeManager:SetSpeed(0)
end

function Cutscene.Resume(self: Class)
    self.TimeManager:SetSpeed(self.PlaybackSpeed)
end

function Cutscene.NextStep(self: Class)
    self.Progress += 1
    self.ProgressChanged:Fire(self.Progress)
end

function Cutscene.ChangeSpeed(self: Class, speed: number)
    self.TimeManager:SetSpeed(speed)
end

function Cutscene.ResetSpeed(self: Class)
    self.TimeManager:SetSpeed(self.PlaybackSpeed)
end

function Cutscene.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Cutscene
