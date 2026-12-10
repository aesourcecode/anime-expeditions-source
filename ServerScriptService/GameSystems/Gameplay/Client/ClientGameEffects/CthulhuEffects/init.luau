local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Geometry = require(ReplicatedStorage.Shared.AttackGeometry)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Presentation = require(script.Presentation)

-- Bind Cthulhu's authored effects and Gaze visuals to the encounter snapshot.
return function(replica)
    local parameters = replica.Data.Parameters
    if not parameters or parameters.Gamemode ~= "CthulhuEvent" then
        return
    end

    -- Presentation
    local maid = Maid.new()
    local root = Instance.new("Folder")
    root.Name = "CthulhuEffects_" .. tostring(replica.Id)
    root.Parent = workspace

    local presentation = Presentation.new(root)
    local gazeHighlight = Instance.new("Highlight")
    gazeHighlight.Name = "GazeTarget"
    gazeHighlight.FillColor = Color3.fromRGB(128, 255, 184)
    gazeHighlight.FillTransparency = 0.55
    gazeHighlight.OutlineTransparency = 0
    gazeHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
    gazeHighlight.Parent = root

    local curseHighlight = gazeHighlight:Clone()
    curseHighlight.Name = "GazeCurse"
    curseHighlight.FillColor = Color3.fromRGB(187, 105, 238)
    curseHighlight.Parent = root

    local turnedModel
    local previousPivot

    -- Functions
    local function restoreFacing()
        if turnedModel and turnedModel.Parent and previousPivot then
            turnedModel:PivotTo(previousPivot)
        end
        turnedModel = nil
        previousPivot = nil
    end

    local function clear()
        presentation:Clear()
        gazeHighlight.Adornee = nil
        curseHighlight.Adornee = nil
        restoreFacing()
    end

    -- Face the marked unit without changing its authoritative combat position.
    local function updateGaze(data)
        local gaze = data.CthulhuGaze
        local target = gaze and Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(gaze.UnitId)
        gazeHighlight.Adornee = target

        local cursed = data.CthulhuCursedUnit
        curseHighlight.Adornee = cursed and Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(cursed) or nil
        if not target or not gaze.BossId then
            restoreFacing()
            return
        end

        local bossModel = Nodes.GET_ENEMY_MODEL:InvokeSelf(gaze.BossId)
        if not bossModel or not bossModel.PrimaryPart then
            return
        end
        if turnedModel ~= bossModel then
            restoreFacing()
            turnedModel = bossModel
            previousPivot = bossModel:GetPivot()
        end

        local origin = bossModel:GetPivot().Position
        local position = target:GetPivot().Position
        local flat = Vector3.new(position.X, origin.Y, position.Z)
        if (flat - origin).Magnitude > 0.01 then
            bossModel:PivotTo(CFrame.lookAt(origin, flat))
        end
    end

    local function update()
        local data = replica.Data
        if not data or data.Active ~= true then
            clear()
            return
        end

        local now = Geometry.ClockTime(data.TelegraphClock, workspace:GetServerTimeNow())
        if not now then
            clear()
            return
        end

        updateGaze(data)
        presentation:Update(data.TelegraphedAttacks or {}, now, data.TelegraphClock.Speed)
    end

    -- Connections
    maid:Add(root)
    maid:Add(clear)
    maid:Add(RunService.RenderStepped:Connect(update))
    replica.Maid:Add(maid)
end
