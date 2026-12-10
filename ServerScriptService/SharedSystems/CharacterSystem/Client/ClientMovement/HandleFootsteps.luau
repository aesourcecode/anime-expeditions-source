local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local footstepFolder = script.Parent.Footsteps

-- consts

const MATERIAL_MAP = {
    [Enum.Material.Concrete] = "Concrete",
    [Enum.Material.SmoothPlastic] = "Concrete",
    [Enum.Material.Metal] = "Concrete",
    [Enum.Material.Cobblestone] = "Concrete",
    [Enum.Material.Brick] = "Concrete",
    [Enum.Material.Ground] = "Dirt",
    [Enum.Material.Sand] = "Dirt",
    [Enum.Material.Sandstone] = "Dirt",
    [Enum.Material.Grass] = "Grass",
    [Enum.Material.LeafyGrass] = "Grass",
    [Enum.Material.Water] = "Water",
    [Enum.Material.Wood] = "Wood",
    [Enum.Material.WoodPlanks] = "Wood"
}

const BASE_SPEED = 18 -- the default roblox speed (just to base at)
const STEP_INTERVAL = 0.6 -- seconds between the steps at the base speed (the one up)
const SPRINT_STEP_INTERVAL = 0.35
const BASE_VOLUME = 0.43 -- the base volume

-- cache

local soundsCache

return function(Config)
    local char = Config.Character
    local maid = Config.Maid
    local player = Config.Player
    local humanoid: Humanoid = char:WaitForChild("Humanoid")
    local humanoidRootPart = char:WaitForChild("HumanoidRootPart")
    local rootPartSize = humanoidRootPart.Size

    local footstepsSound = Instance.new("Sound")

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.ExcludeInstances = { char }

    maid.footstepsSound = footstepsSound

    local ambienceVolume = 1
    maid.ambienceBind = Nodes.BIND_SETTING:InvokeSelf("AmbientVolume", function(value: number)
        ambienceVolume = value
    end)

    if not soundsCache then
        soundsCache = {}
        local soundsToPreload = {}

        for _, folder in footstepFolder:GetChildren() do
            if not folder:IsA("Folder") then
                continue
            end
            local ids = {}

            for _, v in folder:GetChildren() do
                if not v:IsA("Sound") then
                    continue
                end
                table.insert(ids, v.SoundId)
                table.insert(soundsToPreload, v)
            end

            soundsCache[folder.Name] = ids
        end

        ContentProvider:PreloadAsync(soundsToPreload)
    end

    footstepsSound.Parent = humanoidRootPart

    local lastId
    local timeSince = math.huge

    local function getFloorMaterialCategory()
        -- local baseMaterial = soundsCache[MATERIAL_MAP[material] or "Concrete"]
        local rayResult =
            workspace:Raycast(humanoidRootPart.Position, Vector3.new(0, -(rootPartSize.Y + 4), 0), rayParams)

        if not rayResult then
            return "Air"
        end

        local resultInstance = rayResult.Instance

        if string.find(string.lower(resultInstance.Name), "water") then
            return "Water"
        end

        return MATERIAL_MAP[resultInstance.Material] or "Concrete"
    end

    maid.footstepHeartbeat = RunService.Heartbeat:Connect(function(dt: number)
        local vel = (humanoidRootPart :: BasePart).AssemblyLinearVelocity
        local isWalking = Vector2.new(vel.X, vel.Z).Magnitude > 0.5

        if isWalking then
            local material = humanoid.FloorMaterial
            local floorMaterialCategory = getFloorMaterialCategory()

            if floorMaterialCategory == "Air" then
                timeSince = 0
                return
            end

            local isRunning = humanoid.WalkSpeed > BASE_SPEED
            local interval = isRunning and SPRINT_STEP_INTERVAL or STEP_INTERVAL
            timeSince += dt

            if timeSince >= interval then
                timeSince = 0

                -- local ids = soundsCache[MATERIAL_MAP[material] or "Concrete"]
                local ids = soundsCache[floorMaterialCategory]

                if not ids or #ids == 0 then
                    return
                end

                local currId

                if #ids > 1 then
                    repeat
                        currId = ids[math.random(#ids)]
                    until not (currId == lastId)
                else
                    currId = ids[1]
                end

                lastId = currId
                footstepsSound.SoundId = currId

                footstepsSound.Volume = BASE_VOLUME * ambienceVolume
                footstepsSound:Play()
            end

            return
        end

        timeSince = 0
    end)
end
