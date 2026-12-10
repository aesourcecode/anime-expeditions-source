--[[
    Part-Icles Core Module (V3)
    Copyright (C) 2026 Qwinkle

    Changes from V2:
    - Swap-and-pop removal in heartbeat loop (O(1) instead of O(n))
    - Cached emit folder reference
    - InvertMotion: pre-simulates trajectory, plays back in reverse
    - EmitParent: ObjectValue to redirect emitted visuals into a specific parent
    - New Time-based graph blender for Beams (replaces DurationOfBlend/BlendSpeed)
    - Flipbook textures pre-sorted once in GetData, not per-emission
    - os.clock() consistency (no tick())
]]

local RunService = game:GetService("RunService")
local GraphMod = require(script.Graph)
local RangeMod = require(script.Range)
local ParticlesMod = require(script.Particles)
local TypeRegistry = require(script.TypeRegistry)

local Particle = {}
Particle.Beam = {}

Particle.ActiveEmits = {}
Particle.ActiveLoops = {}
Particle.ActiveAnimates = {}
Particle.Connection = nil
Particle._CachedFolder = nil
Particle.TimeManager = nil

function Particle:GetClock()
    local clock = self.TimeManager
    if clock and next(clock) then
        return clock
    end
    return nil
end

function Particle:GetTime()
    local clock = self:GetClock()
    if not clock then
        return os.clock()
    end
    clock:Advance()
    return clock.Time
end

function Particle:Register(pData)
    local clock = pData.Clock
    if clock and next(clock) and pData.VisualPart then
        clock:TrackParticles(pData.VisualPart)
    end
    table.insert(self.ActiveEmits, pData)
end

-- =========================================================
-- APPLY MIXINS (inject methods onto Particle table)
-- =========================================================

require(script.GetData)(Particle)
require(script.Update)(Particle)
require(script.Emit)(Particle)
require(script.EmitAnimate)(Particle)
require(script.EmitModel)(Particle)
require(script.UpdateModel)(Particle)

-- =========================================================
-- SYSTEM ACTIVATION & DEACTIVATION
-- =========================================================

function Particle:Activate()
    if self.Connection then
        return
    end

    self.Connection = RunService.Heartbeat:Connect(function(dt)
        local emits = self.ActiveEmits
        if #emits == 0 then
            return
        end
        local realTime = os.clock()
        local i = 1

        while i <= #emits do
            local pData = emits[i]
            local isDead = false

            local clock = pData.Clock
            local currentTime = realTime
            local itemDT = dt
            if clock and next(clock) then
                clock:Advance()
                currentTime = clock.Time
                itemDT = dt * clock:GetCurrentSpeed()
                pData.LastTime = currentTime
            elseif clock then
                pData.StartTime = realTime - ((pData.LastTime or pData.StartTime) - pData.StartTime)
                pData.Clock = nil
            end

            if pData.Type == "Part" then
                isDead = self:UpdatePart(pData, itemDT, currentTime)
            elseif pData.Type == "Beam" then
                isDead = self:UpdateBeam(pData, itemDT, currentTime)
            elseif pData.Type == "PointLight" then
                isDead = self:UpdatePointLight(pData, itemDT, currentTime)
            elseif pData.Type == "Attachment" then
                isDead = self:UpdateAttachment(pData, itemDT, currentTime)
            elseif pData.Type == "Model" then
                isDead = self:UpdateModel(pData, itemDT, currentTime)
            end

            if isDead then
                if pData.IsAnimate then
                    if
                        pData.AnimateItem
                        and pData.AnimateItem.Parent
                        and pData.AnimateItem:GetAttribute("AnimateLoop")
                    then
                        -- Reset and replay (zero allocation)
                        pData.StartTime = currentTime
                        pData.CurrentStep = 0
                        if pData.AccumulatedDT then
                            pData.AccumulatedDT = 0
                        end
                        if pData.InitialLocalCF then
                            pData.LocalCF = pData.InitialLocalCF
                        end
                        if pData.AccRotX then
                            pData.AccRotX = 0
                            pData.AccRotY = 0
                            pData.AccRotZ = 0
                        end
                        if pData.InitialWorldCF and pData.VisualPart and pData.VisualPart.Parent then
                            if pData.Type == "Model" then
                                pData.VisualPart:PivotTo(pData.InitialWorldCF)
                            else
                                pData.VisualPart.CFrame = pData.InitialWorldCF
                            end
                        end
                        i += 1
                    else
                        if pData.InitialWorldCF and pData.VisualPart and pData.VisualPart.Parent then
                            if pData.Type == "Model" then
                                pData.VisualPart:PivotTo(pData.InitialWorldCF)
                            else
                                pData.VisualPart.CFrame = pData.InitialWorldCF
                            end
                        end
                        if pData.Type == "Beam" then
                            pData.VisualPart.Enabled = false
                        end
                        self.ActiveAnimates[pData.AnimateItem] = nil
                        local n = #emits
                        if i < n then
                            emits[i] = emits[n]
                        end
                        emits[n] = nil
                    end
                else
                    local visualPart = pData.VisualPart
                    if pData.PartLife and pData.PartLife > 0 then
                        local function destroyVisual()
                            if visualPart then
                                visualPart:Destroy()
                            end
                        end
                        if pData.Clock then
                            pData.Clock:Delay(pData.PartLife, destroyVisual)
                        else
                            task.delay(pData.PartLife, destroyVisual)
                        end
                    else
                        if visualPart then
                            visualPart:Destroy()
                        end
                    end
                    local n = #emits
                    if i < n then
                        emits[i] = emits[n]
                    end
                    emits[n] = nil
                end
            else
                i += 1
            end
        end
    end)
end

function Particle:Deactivate()
    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end
    for i = #self.ActiveEmits, 1, -1 do
        local pData = self.ActiveEmits[i]
        if pData.VisualPart then
            pcall(function()
                pData.VisualPart:Destroy()
            end)
        end
        self.ActiveEmits[i] = nil
    end
    for _, aPData in pairs(self.ActiveAnimates) do
        if aPData.InitialWorldCF and aPData.VisualPart then
            if aPData.Type == "Model" then
                pcall(function()
                    aPData.VisualPart:PivotTo(aPData.InitialWorldCF)
                end)
            else
                pcall(function()
                    aPData.VisualPart.CFrame = aPData.InitialWorldCF
                end)
            end
        end
        if aPData.Type == "Beam" and aPData.VisualPart then
            pcall(function()
                aPData.VisualPart.Enabled = false
            end)
        end
    end
    table.clear(self.ActiveAnimates)
    for item, thread in pairs(self.ActiveLoops) do
        pcall(function()
            task.cancel(thread)
        end)
        self.ActiveLoops[item] = nil
    end
    self._CachedFolder = nil
end

function Particle:GetFolder()
    if self._CachedFolder and self._CachedFolder.Parent then
        return self._CachedFolder
    end
    local folder = workspace.Terrain:FindFirstChild("EmittedPartsUsingPart_icle")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "EmittedPartsUsingPart_icle"
        folder.Parent = workspace.Terrain
    end
    Particle._CachedFolder = folder
    return folder
end

-- =========================================================
-- UPDATE: POINTLIGHT
-- =========================================================

function Particle:UpdatePointLight(pData, dt, currentTime)
    local elapsedTime = currentTime - pData.StartTime
    local i = elapsedTime / pData.LifeTime

    if i >= 1 or not pData.VisualPart.Parent then
        return true
    end
    if pData.TotalKeyFrames <= 0 then
        return true
    end

    local targetStep = math.floor(i * pData.TotalKeyFrames)

    if targetStep > pData.CurrentStep then
        pData.CurrentStep = targetStep
        local steppedI = pData.CurrentStep / pData.TotalKeyFrames

        if pData.Graphs.PLRange then
            pData.VisualPart.Range = GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.PLRange, pData.Seeds.PLRange)
        end
        if pData.Graphs.PLBrightness then
            pData.VisualPart.Brightness =
                GraphMod.QueryPointsWithTime(steppedI, pData.Graphs.PLBrightness, pData.Seeds.PLBrightness)
        end
        if pData.Graphs.PLColor then
            pData.VisualPart.Color = GraphMod.QueryColorPointWithTime(steppedI, pData.Graphs.PLColor)
        end
    end

    return false
end

-- =========================================================
-- EMIT: POINTLIGHT
-- =========================================================

function Particle:EmitPointLight(light, link)
    local data = self:GetData(light)
    if not data or not data.RenderTemplate then
        return
    end

    local visualLight = data.RenderTemplate:Clone()
    local parentPart = data.EmitParent or link or light.Parent
    visualLight.Parent = parentPart

    local safeLifeTime = RangeMod.RandomValueFromRange(data.Lifetime)
    if safeLifeTime <= 0 then
        safeLifeTime = 0.001
    end

    local seedRange = data.PLRange and GraphMod.GenerateSeed(data.PLRange) or {}
    local seedBright = data.PLBrightness and GraphMod.GenerateSeed(data.PLBrightness) or {}

    if data.PLRange then
        visualLight.Range = GraphMod.QueryPointsWithTime(0, data.PLRange, seedRange)
    end
    if data.PLBrightness then
        visualLight.Brightness = GraphMod.QueryPointsWithTime(0, data.PLBrightness, seedBright)
    end
    if data.PLColor then
        visualLight.Color = GraphMod.QueryColorPointWithTime(0, data.PLColor)
    end

    local pData = {
        Type = "PointLight",
        VisualPart = visualLight,
        Link = link,
        Clock = self:GetClock(),
        StartTime = self:GetTime(),
        TotalKeyFrames = math.max(1, data.TotalKeyFrames),
        CurrentStep = 0,
        LifeTime = safeLifeTime,
        PartLife = 0,

        Graphs = {
            PLRange = data.PLRange,
            PLBrightness = data.PLBrightness,
            PLColor = data.PLColor
        },
        Seeds = {
            PLRange = seedRange,
            PLBrightness = seedBright
        }
    }

    self:Register(pData)
end

-- =========================================================
-- EMISSION DISPATCHER
-- =========================================================

function Particle:Emit(item, link)
    if not item or not item.Parent then
        return
    end
    if item:IsA("Beam") then
        self:EmitBeam(item, link)
    elseif item:IsA("PointLight") then
        self:EmitPointLight(item, link)
    elseif item:IsA("Attachment") then
        self:EmitAttachment(item, link)
    elseif item:IsA("Model") then
        self:EmitModel(item, link)
    else
        self:EmitPart(item, link)
    end
end

-- =========================================================
-- SCHEDULING & RECURSION
-- =========================================================

function Particle:Enable(item, link, duration)
    local data = self:GetData(item)
    if not data then
        return
    end

    local emissionMode = item:GetAttribute("EmissionMode") or "Emit"
    if emissionMode == "Animate" then
        item:SetAttribute("AnimateLoop", true)
        self:EmitAnimate(item, link)
        return
    end

    local loopDuration = duration or math.huge
    local config = TypeRegistry.getConfig(item)

    if Particle.ActiveLoops[item] then
        task.cancel(Particle.ActiveLoops[item])
    end

    local timeManager = self.TimeManager
    local loop = task.spawn(function()
        local startTime = self:GetTime()
        while true do
            if not item or not item.Parent then
                Particle.ActiveLoops[item] = nil
                break
            end

            if (self:GetTime() - startTime >= loopDuration) or not data.CheckEnabled() then
                Particle.ActiveLoops[item] = nil
                break
            end

            self:Emit(item, link)

            local currentRate = config and config:GetAttribute("Rate") or 10
            if currentRate <= 0 then
                currentRate = 1
            end
            -- TimeManager:Wait so rate respects time-scaling/pausing.
            timeManager:Wait(1 / currentRate)
        end
    end)

    Particle.ActiveLoops[item] = loop
    -- Register with Maid so the loop is cancelled on TimeManager teardown.
    timeManager.Maid:Add(loop)
end

function Particle:EmitAnimate(item, link)
    local existing = self.ActiveAnimates[item]
    if existing then
        if existing.InitialWorldCF then
            existing.VisualPart.CFrame = existing.InitialWorldCF
        end
        if existing.Type == "Beam" then
            existing.VisualPart.Enabled = false
        end
        for idx = #self.ActiveEmits, 1, -1 do
            if self.ActiveEmits[idx] == existing then
                local n = #self.ActiveEmits
                if idx < n then
                    self.ActiveEmits[idx] = self.ActiveEmits[n]
                end
                self.ActiveEmits[n] = nil
                break
            end
        end
        self.ActiveAnimates[item] = nil
    end
    if item:IsA("Beam") then
        self:EmitBeamAnimate(item, link)
    elseif item:IsA("Attachment") then
        self:EmitAttachmentAnimate(item, link)
    elseif item:IsA("Model") then
        self:EmitModelAnimate(item, link)
    else
        self:EmitPartAnimate(item, link)
    end
end

function Particle:EnableEmit(item, link)
    local timeManager = self.TimeManager
    local emissionMode = item:GetAttribute("EmissionMode") or "Emit"
    if emissionMode == "Animate" then
        local emitDelay = item:GetAttribute("EmitDelay") or 0
        local function doAnimate()
            self:EmitAnimate(item, link)
        end
        if emitDelay > 0 then
            -- TimeManager:Wait so the delay respects time-scaling/pausing.
            local delayThread = task.spawn(function()
                timeManager:Wait(emitDelay)
                doAnimate()
            end)
            timeManager.Maid:Add(delayThread)
        else
            doAnimate()
        end
        return
    end

    local emitCount = item:GetAttribute("EmitCount") or 1
    local emitDelay = item:GetAttribute("EmitDelay") or 0
    local emitDuration = item:GetAttribute("EmitDuration") or 0

    local config = TypeRegistry.getConfig(item)

    local function doEmit()
        for i = 1, emitCount do
            self:Emit(item, link)
        end

        if emitDuration > 0 then
            if config then
                config:SetAttribute("Enabled", true)
            end
            self:Enable(item, link, emitDuration)

            -- TimeManager:Wait so the disable respects time-scaling/pausing.
            local disableThread = task.spawn(function()
                timeManager:Wait(emitDuration)
                if config and config.Parent then
                    config:SetAttribute("Enabled", false)
                end
            end)
            timeManager.Maid:Add(disableThread)
        end
    end

    if emitDelay > 0 then
        -- Replace task.delay with spawn + TimeManager:Wait for consistent time-scaling.
        local delayThread = task.spawn(function()
            timeManager:Wait(emitDelay)
            doEmit()
        end)
        timeManager.Maid:Add(delayThread)
    else
        doEmit()
    end
end

function Particle:AbsoluteEmit(item, _parentFiredPE)
    local clock = self:GetClock()
    if clock and _parentFiredPE == nil then
        clock:TrackParticles(item)
    end
    if item:GetAttribute("Transformed") then
        self:EnableEmit(item, nil)
        return
    end

    local shouldFirePE = (item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model")) and not _parentFiredPE
    if shouldFirePE then
        ParticlesMod.EnableEmit(item, self:GetClock())
    end

    for _, child in item:GetChildren() do
        if item:IsA("BasePart") and child:IsA("BasePart") and not child:GetAttribute("Transformed") then
            continue
        end
        self:AbsoluteEmit(child, shouldFirePE)
    end
end

return Particle
