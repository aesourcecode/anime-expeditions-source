--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Distortion/Canvas  -  the one shared glass plane every Distortion draws on. Each live Distortion
    adds one contribution a frame (Canvas.accumulate, into preallocated arrays); Canvas.applyFrame,
    after the camera shake, sums them into the height field (Distortion/Field), locks the plane to the
    camera and writes its vertices once.
    One plane per client: overlapping glass culls itself. The plugin's engine and a game's module
    share it, first claimant wins (a heartbeat attribute); the other goes dormant.
    The plane's Transparency is the lowest of the contributions' (strongest glass wins); above 1 is
    the engine's overdrive, used only when every contribution allows it, and dropped for good if the
    engine ever clamps it. Idle, the plane turns SmoothPlastic with its Highlight off, since glass at
    Transparency 1 still shows a sheen.
]]

local Lighting = game:GetService("Lighting")

local Field = require(script.Parent.Field)
local PlaneBuilder = require(script.Parent.PlaneBuilder)
local VisualHost = require(script.Parent.Parent.VisualHost)
local Log = require(script.Parent.Parent.Log)

local Canvas = {}

-- The mesh plane hugs the camera so little stands between; tile lenses stand farther, or
-- they would overlap and cull each other.
local MESH_DIST = 1
local TILE_DIST = 3.5
local MESH_OFFSET = CFrame.new(0, 0, -MESH_DIST)
local MARGIN = 1.15
-- Vertices never come nearer the camera than this, clear of the near clip.
local HEIGHT_CLAMP = MESH_DIST * 0.45
-- Displacement tapers to 0 across this band at the border, so the edges never show.
local EDGE_BAND = 0.12
-- Glass refracts the skybox, smearing the sun into a blob: the field lies flat in a hole
-- around the sun. Squared radii, in aspect-corrected UV.
local SUN_HOLE_IN2 = 0.09 * 0.09
local SUN_HOLE_OUT2 = 0.26 * 0.26
-- Amplitude is in slope units: height = amp * halfH * SLOPE_K looks alike at any FOV or
-- resolution.
local SLOPE_K = 0.22
local IDLE_PARK_SECONDS = 2
local MAX_CONTRIB = 64
local BASE_TRANSPARENCY = 0.3
local HEARTBEAT_STALE = 1

-- Contributions (the cursor resets every frame).
local cKind = table.create(MAX_CONTRIB)
local cAmp = table.create(MAX_CONTRIB)
local cWavelength = table.create(MAX_CONTRIB)
local cPhase = table.create(MAX_CONTRIB)
local cDir = table.create(MAX_CONTRIB)
local cNoiseScale = table.create(MAX_CONTRIB)
local cLensRadius = table.create(MAX_CONTRIB)
local cEpicU = table.create(MAX_CONTRIB)
local cEpicV = table.create(MAX_CONTRIB)
local cSeed = table.create(MAX_CONTRIB)
local cAmplify = table.create(MAX_CONTRIB)
local cAllowOver = table.create(MAX_CONTRIB)
local cTrans = table.create(MAX_CONTRIB)
local cRes = table.create(MAX_CONTRIB)
local cursor = 0
local overflowWarned = false

local meshCanvas = nil -- PlaneBuilder.buildMesh result
local tileCanvas = nil -- PlaneBuilder.buildTiles result
local building = false
local meshTierAvailable = nil -- nil until probed
local overdriveLatched = false -- the engine clamped a value over 1: stay safe
local idleSince = nil
local dormant = false -- another engine owns the plane
local dormantWarned = false
local ownerSerial = math.floor((os.clock() % 1000) * 1000000)
local height = nil -- sized per mesh build (resolution-dependent)
local tileHeight = table.create(PlaneBuilder.TILE_W * PlaneBuilder.TILE_H)
local baseU = nil -- normalized coords, built lazily per tier
local baseV = nil
local tileU = nil
local tileV = nil
local edgeW = nil -- per-vertex border taper (mesh tier)

local function buildNormCoords(w, h)
    local u = table.create(w * h)
    local v = table.create(w * h)
    for gy = 0, h - 1 do
        for gx = 0, w - 1 do
            local k = gy * w + gx + 1
            u[k] = gx / (w - 1)
            v[k] = gy / (h - 1)
        end
    end
    return u, v
end

-- Smoothstep taper from 0 at the UV border to 1 past EDGE_BAND.
local function buildEdgeWindow(u, v, count)
    local w = table.create(count)
    for k = 1, count do
        local d = math.min(u[k], 1 - u[k], v[k], 1 - v[k]) / EDGE_BAND
        if d > 1 then
            d = 1
        end
        w[k] = d * d * (3 - 2 * d)
    end
    return w
end

-- Idle windows swap to SmoothPlastic with the Highlight off (glass at 1 still sheens);
-- written only on a change. A new mesh takes the current state.
local dimmed = false
local function applyDimToMesh()
    if not meshCanvas then
        return
    end
    local part = meshCanvas.part
    part.Material = dimmed and Enum.Material.SmoothPlastic or Enum.Material.Glass
    if dimmed then
        part.Transparency = 1
    end
    if meshCanvas.highlight then
        meshCanvas.highlight.Enabled = not dimmed
    end
end
local function setDimmed(on)
    if dimmed == on then
        return
    end
    dimmed = on
    applyDimToMesh()
    if tileCanvas then
        local mat = on and Enum.Material.SmoothPlastic or Enum.Material.Glass
        for i = 1, tileCanvas.count do
            tileCanvas.tiles[i].Material = mat
            if on then
                tileCanvas.tiles[i].Transparency = 1
            end
            local hl = tileCanvas.highlights[i]
            if hl then
                hl.Enabled = not on
            end
        end
    end
end

-- kindId: 1 Ripple, 2 Wave, 3 Noise, 4 Bulge, 5 Pinch. Called every live frame; atten
-- pulls the transparency toward 1 for distance fades. res: the mesh width asked for; the
-- largest live request wins, never lowered until teardown.
function Canvas.accumulate(
    kindId,
    amp,
    wavelength,
    phase,
    dirRad,
    noiseScale,
    lensRadius,
    epicU,
    epicV,
    seed,
    amplify,
    allowOver,
    trans,
    atten,
    res
)
    if dormant then
        return
    end
    if cursor >= MAX_CONTRIB then
        if not overflowWarned then
            overflowWarned = true
            Log.warn(
                "[Part-Icles] Distortion: more than "
                    .. MAX_CONTRIB
                    .. " simultaneous effects; extras dropped this frame"
            )
        end
        return
    end
    cursor += 1
    cKind[cursor] = kindId
    cAmp[cursor] = amp
    cWavelength[cursor] = wavelength
    cPhase[cursor] = phase
    cDir[cursor] = dirRad
    cNoiseScale[cursor] = noiseScale
    cLensRadius[cursor] = lensRadius
    cEpicU[cursor] = epicU
    cEpicV[cursor] = epicV
    cSeed[cursor] = seed
    cAmplify[cursor] = amplify
    cAllowOver[cursor] = allowOver
    -- Above 1 asks for overdrive; atten pulls toward 1 from either side.
    local t = math.clamp(trans or BASE_TRANSPARENCY, 0, 10)
    local a = math.clamp(atten or 1, 0, 1)
    cTrans[cursor] = 1 - (1 - t) * a
    cRes[cursor] = res or PlaneBuilder.RES_W
end

-- Another engine's live plane, with its heartbeat.
local function foreignCanvasLive()
    local existing = VisualHost.root():FindFirstChild("__PartIclesDistortion")
    if not existing then
        return false
    end
    if existing:GetAttribute("_ownerSerial") == ownerSerial then
        return false
    end
    local hb = existing:GetAttribute("_hb")
    if typeof(hb) == "number" and (os.clock() - hb) < HEARTBEAT_STALE then
        return true
    end
    -- Its heartbeat is stale: its owner died. Take over.
    pcall(function()
        existing:Destroy()
    end)
    return false
end

local function goDormant()
    dormant = true
    if not dormantWarned then
        dormantWarned = true
        Log.warn(
            "[Part-Icles] Distortion: another Part-Icles engine owns the screen canvas; this engine's distortions are disabled"
        )
    end
end

-- Bumped by reset(), so a mesh build finishing after a teardown is thrown away.
local buildGen = 0

-- Grid height for a width, at 24:14.
local function deriveResH(resW)
    return math.max(4, math.floor(resW * PlaneBuilder.RES_H / PlaneBuilder.RES_W + 0.5))
end

-- Installs a finished mesh as the live plane, destroy and parent in one go so no frame
-- lacks a plane.
local function installMeshBuild(built)
    local old = meshCanvas
    meshCanvas = nil
    if old then
        pcall(function()
            old.part:Destroy()
        end)
        pcall(function()
            old.em:Destroy()
        end)
    end
    built.part:SetAttribute("_ownerSerial", ownerSerial)
    built.part:SetAttribute("_PartIcleEmit", true)
    built.part.Transparency = BASE_TRANSPARENCY
    built.part.Parent = VisualHost.getCanvasParent()
    meshCanvas = built
    local count = built.resW * built.resH
    baseU, baseV = buildNormCoords(built.resW, built.resH)
    edgeW = buildEdgeWindow(baseU, baseV, count)
    height = table.create(count)
    applyDimToMesh()
end

local function ensureCanvas(targetResW)
    if meshCanvas or tileCanvas or building then
        return
    end
    if foreignCanvasLive() then
        goDormant()
        return
    end
    if meshTierAvailable == nil then
        meshTierAvailable = PlaneBuilder.probeMesh()
    end
    building = true
    local myGen = buildGen
    task.spawn(function()
        if meshTierAvailable then
            local built = PlaneBuilder.buildMesh(targetResW, deriveResH(targetResW))
            -- CreateMeshPartAsync yields; reset() may have run meanwhile.
            if buildGen ~= myGen then
                if built then
                    pcall(function()
                        built.part:Destroy()
                    end)
                    pcall(function()
                        built.em:Destroy()
                    end)
                end
                return
            end
            if built then
                installMeshBuild(built)
                building = false
                return
            end
            -- Failed mid-session: no mesh tier this session.
            meshTierAvailable = false
        end
        if buildGen ~= myGen then
            return
        end
        local tiles = PlaneBuilder.buildTiles()
        tiles.model:SetAttribute("_ownerSerial", ownerSerial)
        tiles.model:SetAttribute("_PartIcleEmit", true)
        tiles.model.Parent = VisualHost.getCanvasParent()
        tileCanvas = tiles
        tileU, tileV = buildNormCoords(PlaneBuilder.TILE_W, PlaneBuilder.TILE_H)
        building = false
    end)
end

-- A higher resolution was asked for: built in the background, the old plane swapped out
-- when done.
local function upgradeMesh(targetResW)
    building = true
    local myGen = buildGen
    task.spawn(function()
        local built = PlaneBuilder.buildMesh(targetResW, deriveResH(targetResW))
        if buildGen ~= myGen then
            if built then
                pcall(function()
                    built.part:Destroy()
                end)
                pcall(function()
                    built.em:Destroy()
                end)
            end
            return
        end
        if built then
            installMeshBuild(built)
        end
        building = false
    end)
end

-- The plane's Transparency: overdrive (Amplify, the most of them) only when every
-- contribution allows it, else the lowest of their graphs; never after a clamp.
local function resolveTransparency()
    if cursor == 0 then
        return 1
    end
    if not overdriveLatched then
        local allOver = true
        local maxAmplify = 0
        for i = 1, cursor do
            if not cAllowOver[i] then
                allOver = false
                break
            end
            if cAmplify[i] > maxAmplify then
                maxAmplify = cAmplify[i]
            end
        end
        if allOver and maxAmplify > 0 then
            return math.clamp(maxAmplify, 4, 10)
        end
    end
    local minT = 10
    for i = 1, cursor do
        if cTrans[i] < minT then
            minT = cTrans[i]
        end
    end
    if overdriveLatched and minT > 1 then
        return BASE_TRANSPARENCY
    end
    return math.clamp(minT, 0, 10)
end

local function evalContributions(buf, u, v, count, aspect, ampScale)
    Field.zero(buf, count)
    for i = 1, cursor do
        -- A zero amplitude carries only transparency.
        if cAmp[i] ~= 0 then
            Field.accumulate(
                cKind[i],
                buf,
                u,
                v,
                count,
                aspect,
                cAmp[i] * ampScale,
                cWavelength[i],
                cPhase[i],
                cDir[i],
                cNoiseScale[i],
                cLensRadius[i],
                cEpicU[i],
                cEpicV[i],
                cSeed[i]
            )
        end
    end
end

local function applyMesh(cam, wantT)
    local canvas = meshCanvas
    local halfH = MESH_DIST * math.tan(math.rad(cam.FieldOfView) * 0.5) * MARGIN
    local vps = cam.ViewportSize
    local aspect = vps.X / math.max(1, vps.Y)
    local halfW = halfH * aspect
    local part = canvas.part
    part.CFrame = cam.CFrame * MESH_OFFSET
    part:SetAttribute("_hb", os.clock())
    -- Coverage via Size X/Y (mesh XY is unit extents); Z stays 1:1 studs.
    part.Size = Vector3.new(halfW * 2, halfH * 2, canvas.meshSizeZ)
    -- Should the engine clamp a value over 1, the safe value stays for the session.
    part.Transparency = wantT
    if wantT > 1 and math.abs(part.Transparency - wantT) > 0.01 then
        overdriveLatched = true
        part.Transparency = BASE_TRANSPARENCY
    end
    local count = canvas.resW * canvas.resH
    evalContributions(height, baseU, baseV, count, aspect, halfH * SLOPE_K)

    -- The sun's place on screen for the hole (plane V runs up, screen Y down).
    local sunOn = false
    local sunU, sunVbase = 0, 0
    local sunVp, sunInView = cam:WorldToViewportPoint(cam.CFrame.Position + Lighting:GetSunDirection() * 1000)
    if sunInView and sunVp.Z > 0 then
        sunOn = true
        sunU = sunVp.X / math.max(1, vps.X)
        sunVbase = 1 - sunVp.Y / math.max(1, vps.Y)
    end

    local em, ids, baseX, baseY = canvas.em, canvas.ids, canvas.baseX, canvas.baseY
    for i = 1, count do
        local z = height[i] * edgeW[i]
        if sunOn then
            local dx = (baseU[i] - sunU) * aspect
            local dy = baseV[i] - sunVbase
            local d2 = dx * dx + dy * dy
            if d2 < SUN_HOLE_OUT2 then
                if d2 <= SUN_HOLE_IN2 then
                    z = 0
                else
                    local t = (d2 - SUN_HOLE_IN2) / (SUN_HOLE_OUT2 - SUN_HOLE_IN2)
                    z = z * t * t * (3 - 2 * t)
                end
            end
        end
        if z > HEIGHT_CLAMP then
            z = HEIGHT_CLAMP
        elseif z < -HEIGHT_CLAMP then
            z = -HEIGHT_CLAMP
        end
        em:SetPosition(ids[i], Vector3.new(baseX[i], baseY[i], z))
    end
end

local function applyTiles(cam)
    local canvas = tileCanvas
    local count = canvas.count
    local vps = cam.ViewportSize
    local aspect = vps.X / math.max(1, vps.Y)
    evalContributions(tileHeight, tileU, tileV, count, aspect, 1)
    canvas.model:SetAttribute("_hb", os.clock())
    -- Transparency graphs on this tier scale tile opacity: minT 1 = faded out.
    local minT = 1
    for i = 1, cursor do
        if cTrans[i] < minT then
            minT = cTrans[i]
        end
    end
    local transFactor = 1 - math.clamp(minT, 0, 1)
    local camCF = cam.CFrame
    for i = 1, count do
        local dirCF = camCF * CFrame.Angles(canvas.pitchAng[i], canvas.yawAng[i], 0)
        canvas.writeCFs[i] = CFrame.lookAt(camCF.Position + dirCF.LookVector * TILE_DIST, camCF.Position)
        -- Idle tiles are invisible; strength pulls toward 0.5. This tier loses the sign.
        local mag = math.clamp(math.abs(tileHeight[i]) * 2, 0, 1)
        canvas.tiles[i].Transparency = 1 - mag * 0.5 * transFactor
    end
    workspace:BulkMoveTo(canvas.tiles, canvas.writeCFs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- A render step write lags a native camera move by a frame, so the plane also follows the
-- camera's CFrame signal (mesh tier only; tiles would be too heavy).
local camConn = nil
local camConnCam = nil
local function relockToCam()
    if meshCanvas and camConnCam and meshCanvas.part.Parent then
        meshCanvas.part.CFrame = camConnCam.CFrame * MESH_OFFSET
    end
end
local function ensureCamWeld(cam)
    if camConnCam == cam then
        return
    end
    if camConn then
        camConn:Disconnect()
    end
    camConnCam = cam
    camConn = cam:GetPropertyChangedSignal("CFrame"):Connect(relockToCam)
end
local function dropCamWeld()
    if camConn then
        camConn:Disconnect()
        camConn = nil
    end
    camConnCam = nil
end

local function parkCanvas()
    dropCamWeld()
    if meshCanvas then
        pcall(function()
            meshCanvas.part.Parent = nil
        end)
    end
    if tileCanvas then
        pcall(function()
            tileCanvas.model.Parent = nil
        end)
    end
end

-- A plane destroyed from outside (another engine's sweep, Explorer) is dropped and
-- rebuilt.
local function unparkCanvas()
    if meshCanvas and not meshCanvas.part.Parent then
        local ok = pcall(function()
            meshCanvas.part.Parent = VisualHost.getCanvasParent()
        end)
        if not ok then
            pcall(function()
                meshCanvas.em:Destroy()
            end)
            meshCanvas = nil
        end
    end
    if tileCanvas and not tileCanvas.model.Parent then
        local ok = pcall(function()
            tileCanvas.model.Parent = VisualHost.getCanvasParent()
        end)
        if not ok then
            tileCanvas = nil
        end
    end
end

function Canvas.applyFrame()
    local hadWork = cursor > 0
    local cam = workspace.CurrentCamera
    if not cam then
        cursor = 0
        return
    end
    if not hadWork then
        -- Idle: still camera-locked (a still pane reads as a glass sheet), the field
        -- zeroed once.
        local live = (meshCanvas and meshCanvas.part.Parent) or (tileCanvas and tileCanvas.model.Parent)
        if live then
            if meshCanvas then
                ensureCamWeld(cam)
            end
            if idleSince == nil then
                idleSince = os.clock()
                if meshCanvas then
                    applyMesh(cam, 1)
                else
                    applyTiles(cam)
                end
                setDimmed(true)
            elseif os.clock() - idleSince >= IDLE_PARK_SECONDS then
                parkCanvas()
            else
                if meshCanvas then
                    meshCanvas.part.CFrame = cam.CFrame * MESH_OFFSET
                    meshCanvas.part:SetAttribute("_hb", os.clock())
                elseif tileCanvas then
                    applyTiles(cam)
                end
            end
        end
        return
    end
    idleSince = nil
    -- When the other owner is gone, this engine takes the plane back.
    if dormant then
        if foreignCanvasLive() then
            cursor = 0
            return
        end
        dormant = false
    end
    -- A parked plane is invisible to the other engine's check, so it may have claimed one
    -- meanwhile.
    local parked = (meshCanvas and not meshCanvas.part.Parent) or (tileCanvas and not tileCanvas.model.Parent)
    if parked and foreignCanvasLive() then
        goDormant()
        cursor = 0
        return
    end
    unparkCanvas()
    -- The largest live request wins.
    local targetRes = PlaneBuilder.RES_W
    for i = 1, cursor do
        if cRes[i] > targetRes then
            targetRes = cRes[i]
        end
    end
    ensureCanvas(targetRes)
    -- Mid-upgrade the old plane keeps drawing.
    if dormant or (not meshCanvas and not tileCanvas) then
        cursor = 0
        return
    end
    if meshCanvas and not building and meshCanvas.resW < targetRes then
        upgradeMesh(targetRes)
    end
    local wantT = resolveTransparency()
    -- Every contribution faded to 1: the plane dims (glass at 1 still sheens).
    setDimmed(wantT >= 0.999 and wantT <= 1)
    if meshCanvas then
        ensureCamWeld(cam)
        applyMesh(cam, wantT)
    else
        applyTiles(cam)
    end
    cursor = 0
end

-- Teardown; the next Activate probes again (permissions may change).
function Canvas.reset()
    dropCamWeld()
    if meshCanvas then
        pcall(function()
            meshCanvas.part:Destroy()
        end)
        pcall(function()
            meshCanvas.em:Destroy()
        end)
        meshCanvas = nil
    end
    if tileCanvas then
        pcall(function()
            tileCanvas.model:Destroy()
        end)
        tileCanvas = nil
    end
    cursor = 0
    building = false
    buildGen += 1
    meshTierAvailable = nil
    overdriveLatched = false
    idleSince = nil
    dimmed = false
    dormant = false
    dormantWarned = false
    overflowWarned = false
end

return Canvas
