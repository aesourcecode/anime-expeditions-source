local DebrisService = game:GetService("Debris")
local HTTP = game:GetService("HttpService")
const RuntimeAssetDownload = require("./RuntimeAssetDownload")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Products = require(Shared:WaitForChild("Information"):WaitForChild("Products"))
local isClient = RunService:IsClient()
if isClient and not game:IsLoaded() and RunService:IsRunning() then
    game.Loaded:Wait()
end

local DelayedThreads = {}
local BatchedThreads = {}
local DeferredThreads = {}
local DebounceData = {}

local restoreShiftLock
local emoteSounds = {}

local Utils = {}
Utils.Timer = require(script.Timer)

local CHARS = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
local BASE = #CHARS
local lookup = {}
for i = 1, #CHARS do
    lookup[CHARS:sub(i, i)] = i - 1
end

for _, module in script:GetChildren() do
    if module:IsA("ModuleScript") then
        local startTime = tick()
        local success, result = pcall(require, module)
        if success then
            Utils[module.Name] = result
            -- print(module.Name, tick() - startTime)
        end
    end
end

function Utils:ReparentInstances(instances: { Instance }, reParent: Instance)
    if not instances or not reParent then
        return
    end
    for _, instance in instances do
        instance.Parent = reParent
    end
end

function Utils:RollChance(targetChance: number, seed: number): boolean
    local random = Random.new(seed)
    return random:NextNumber() <= targetChance
end

function Utils:TrimString(str: string)
    if type(str) ~= "string" then
        return ""
    end
    -- Trim leading and trailing spaces
    str = str:gsub("^%s*(.-)%s*$", "%1")
    -- Remove all inner whitespace (spaces, tabs, newlines)
    str = str:gsub("%s+", "")
    return string.lower(str)
end

function Utils:IsVisible(object: BasePart | Model | CFrame): boolean
    local camera = game.Workspace.CurrentCamera

    local position = nil
    if typeof(object) == "Instance" then
        position = object:GetPivot().Position
    elseif typeof(object) == "CFrame" then
        position = object.Position
    elseif typeof(object) == "Vector3" then
        position = object
    end

    local screenPoint, onScreen = camera:WorldToViewportPoint(position)
    if not onScreen then
        return false
    end

    return true
end

function Utils:TrimNumber(value: number, decimals: number)
    local factor = 10 ^ decimals
    return math.floor(value * factor) / factor
end

function Utils:Bezier(p0, p1, p2, t)
    return p0:Lerp(p1, t):Lerp(p1:Lerp(p2, t), t)
end

const maxDownloadAttempts = 10
const downloadAttemptDelay = 1

function Utils:TryDownloadAsset(assetId: number, unpackAsset: boolean?, maxAttempts: number?): Instance?
    assert(RunService:IsServer() or not RunService:IsRunning(), "Tried to download asset on client!")

    local maxAttempts = maxAttempts or maxDownloadAttempts
    return RuntimeAssetDownload(assetId, unpackAsset, maxAttempts, downloadAttemptDelay)
end

function Utils:SerializeTable(tbl: {}, indent: number, visited: {})
    local indent = indent or 0
    local visited = visited or {}

    if visited[tbl] then
        return "<cycle>"
    end
    visited[tbl] = true

    local spacing = string.rep("    ", indent)
    local result = "{\n"

    for key, value in tbl do
        local keyStr = typeof(key) == "string" and key or tostring(key)

        local valueStr
        if typeof(value) == "table" then
            valueStr = self:SerializeTable(value, indent + 1, visited)
        elseif typeof(value) == "string" then
            valueStr = `"{value}"`
        else
            valueStr = tostring(value)
        end

        result ..= spacing .. "    [" .. keyStr .. "] = " .. valueStr .. ",\n"
    end

    result ..= spacing .. "}"
    return result
end

function Utils:FixAccessories(humanoid: Humanoid)
    local character = humanoid.Parent
    local accessories = humanoid:GetAccessories()
    if not accessories or not next(accessories) then
        return
    end

    local mainFolder = character:FindFirstChild("AccessoryFolder") or Instance.new("Folder", character)
    mainFolder.Name = "AccessoryFolder"

    for _, accessory: Accessory in humanoid:GetAccessories() do
        local newAccesoryFolder = Instance.new("Folder", mainFolder)
        newAccesoryFolder.Name = accessory.Name
        newAccesoryFolder:AddTag("ReplacedAccessory")
        newAccesoryFolder:SetAttribute("AccessoryType", accessory.AccessoryType.Name)

        for i, v in accessory:GetDescendants() do
            if v:IsA("BasePart") then
                v.CanCollide = false
                v.CanQuery = false
                v.Massless = true
            end
        end

        for _, child: Instance in accessory:GetChildren() do
            local clone = child:Clone()
            clone.Parent = newAccesoryFolder
        end

        accessory:Destroy()
    end
end

function Utils:FindClosestSegment(waypoints: { [number]: Vector3 }, position: Vector3): number
    local closestIndex = 1
    local closestDistance = math.huge

    for i = 1, #waypoints - 1 do
        local a = waypoints[i]
        local b = waypoints[i + 1]

        local ab = b - a
        local t = ((position - a):Dot(ab)) / ab:Dot(ab)
        t = math.clamp(t, 0, 1)

        local closestPoint = a + ab * t
        local dist = (position - closestPoint).Magnitude

        if dist < closestDistance then
            closestDistance = dist
            closestIndex = i
        end
    end

    return closestIndex
end

function Utils:ParseDateString(str: string) -- "12/25/2025"
    if not str or typeof(str) ~= "string" then
        return
    end
    local dateStrings = string.split(str, "/")
    local m, d, y = dateStrings[1], dateStrings[2], dateStrings[3]
    local h, min, s = dateStrings[4], dateStrings[5], dateStrings[6]
    return os.time({ month = m, day = d, year = y, hour = h or 0, min = min or 0, sec = s or 0 })
end

function Utils:GetFilteredText(player: Player, text: string): string
    local placeholderText = "#####"

    -- Apply filter
    local success, textFilterResult = pcall(function()
        return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
    end)

    if not success then
        warn(textFilterResult)
        return placeholderText
    end

    -- Get filtered string
    local success, filteredText = pcall(function()
        return textFilterResult:GetNonChatStringForBroadcastAsync()
    end)

    if not success then
        warn(filteredText)
        return placeholderText
    end

    return filteredText
end

function Utils:IsLocalFile(): boolean
    return game.PlaceId == 0
end

function Utils:ForEach(array: {}, callback, ...)
    for _, v in array do
        callback(v, ...)
    end
end

function Utils:CheckPhysics(part: BasePart): boolean
    if not part then
        return
    end
    if part.CanCollide and #part:GetTouchingParts() > 0 then
        return true
    end
end

function Utils:FindBatchedEntries(tbl: {}, total: {}?): {}
    local total = total or {}

    for key, value in tbl do
        if typeof(value) ~= "table" then
            continue
        end

        if not value.Asset then
            self:FindBatchedEntries(value, total)
            continue
        end

        table.insert(total, value)
    end

    return total
end

function Utils:CleanUp(custom_task: any, reset: boolean?)
    local resetValue = if reset then nil else custom_task

    if type(custom_task) == "function" then
        custom_task()
        custom_task = resetValue
    elseif typeof(custom_task) == "Instance" and custom_task:IsA("AnimationTrack") then
        custom_task:Stop()
        custom_task = resetValue
    elseif typeof(custom_task) == "Instance" and custom_task:IsA("Tween") then
        custom_task:Cancel()
        custom_task = resetValue
    elseif typeof(custom_task) == "RBXScriptConnection" then
        custom_task:Disconnect()
        custom_task = resetValue
    elseif typeof(custom_task) == "thread" then
        local success, result = pcall(task.cancel, custom_task)
        if not success then
            warn("unable to cancel thread!\n", debug.traceback())
        end
        custom_task = resetValue
    elseif typeof(custom_task) == "table" and not custom_task.Destroy then
        if custom_task.Disconnect then
            custom_task:Disconnect()
            custom_task = resetValue
        else
            for _, nestedTask in custom_task do
                self:CleanUp(nestedTask)
            end
        end
    elseif custom_task.Destroy then
        custom_task:Destroy()
        custom_task = resetValue
    end
end

function Utils:GetPosition(a: any): Vector3
    if typeof(a) == "Instance" then
        if a:IsA("BasePart") then
            return a.Position
        elseif a:IsA("Model") then
            local primary = a.PrimaryPart
            if primary then
                return primary.Position
            end
            return a:GetPivot().Position
        end
    elseif typeof(a) == "CFrame" then
        return a.Position
    elseif typeof(a) == "Vector3" then
        return a
    end

    error(`Invalid argument passed to GetPosition {typeof(a)}`)
end

function Utils:GetMagnitude(a: any, b: any, ignoreY: boolean?): number
    local posA = self:GetPosition(a)
    local posB = self:GetPosition(b)

    if ignoreY then
        posA *= Vector3.new(1, 0, 1)
        posB *= Vector3.new(1, 0, 1)
    end

    return (posA - posB).Magnitude
end

function Utils:GetValidCharacter(player: Player?): Model?
    if not player or not player.Parent then
        return
    end
    local character = player.Character or player.CharacterAdded:Wait()
    if character and character.Parent and character.PrimaryPart then
        return character
    else
        warn("character not found for", player.Name)
    end
end

function Utils:CloneCharacterModel(player: Player | Model, clearVFX: boolean?, clearCosmetic: boolean?): Model?
    local character = player:IsA("Model") and player or player.Character
    if not character then
        return
    end

    character.Archivable = true
    local clone = character:Clone()
    character.Archivable = false

    for i, v in clone:GetDescendants() do
        -- A passenger's seat weld points outside the cloned avatar.
        if v:IsA("WeldConstraint") then
            local part0, part1 = v.Part0, v.Part1
            if (part0 and not part0:IsDescendantOf(clone)) or (part1 and not part1:IsDescendantOf(clone)) then
                v:Destroy()
                continue
            end
        end

        if v:IsA("LocalScript") or v:IsA("Script") or v:IsA("ModuleScript") then
            v:Destroy()
        end

        if clearVFX and (v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail")) then
            v:Destroy()
        end

        if clearCosmetic and v:HasTag("COSMETIC_MODEL") then
            v:Destroy()
        end

        if v:IsA("ForceField") then
            v:Destroy()
        end

        if v:HasTag("Mount") then
            v:Destroy()
        end
    end

    return clone
end

function Utils:RemoveWeldsFromPart(part: BasePart)
    if not part or not part:IsA("BasePart") then
        return
    end
    for _, child in part:GetChildren() do
        if child:IsA("WeldConstraint") or child:IsA("Weld") or child:IsA("Snap") then
            child:Destroy()
        end
    end
end

function Utils:IsBoxesCollide(cf1: CFrame, size1: Vector3, cf2: CFrame, size2: Vector3): boolean
    local relative = cf1:PointToObjectSpace(cf2.Position)
    local half1 = size1 * 0.5
    local half2 = size2 * 0.5
    if math.abs(relative.X) > (half1.X + half2.X) then
        return false
    end
    if math.abs(relative.Y) > (half1.Y + half2.Y) then
        return false
    end
    if math.abs(relative.Z) > (half1.Z + half2.Z) then
        return false
    end
    return true
end

function Utils:WeldItemToCharacter(character: Model, itemModel: Model)
    local handle = itemModel:FindFirstChild("Handle")
    if not handle then
        return
    end
    local weldToLimb = handle:GetAttribute("WeldLimb") or "Right Arm"
    local limb = character:FindFirstChild(weldToLimb)

    itemModel:PivotTo(limb.CFrame)
    handle.Anchored = false
    local joint = Instance.new("Motor6D")
    joint.Part0 = handle
    joint.Part1 = character[weldToLimb]
    joint.Parent = handle
    joint.Name = "Handle"

    for _, part in itemModel:GetDescendants() do
        if not part:IsA("BasePart") or part == handle then
            continue
        end
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = part
        weld.Part1 = handle
        weld.Parent = part
        part.Anchored = false
    end
end

function Utils:Defer(actionId: string, duration: number, callback: () -> ()): thread
    local debounceData = DebounceData[actionId]
    if not debounceData then
        debounceData = {}
        DebounceData[actionId] = debounceData
    end

    if not debounceData.Thread then
        debounceData.Thread = task.delay(duration, function()
            DebounceData[actionId] = nil
            callback()
        end)
    end
    return debounceData.Thread
end

function Utils:GetDeferredCallback(callback: () -> (), duration: number): thread
    local actionId = tostring(callback)

    return function()
        return Utils:Defer(actionId, duration, callback)
    end
end

function Utils:ReconcilePath(toReconcile: { any }, path: { any })
    local currentValue = toReconcile

    for _, key in path do
        if type(currentValue[key]) ~= "table" then
            currentValue[key] = {}
        end
        currentValue = currentValue[key]
    end
    return currentValue
end

function Utils:ReconcileSet(toReconcile: { any }, path: { any }, value: any)
    local reconcilePath = table.clone(path)
    local lastKey = table.remove(reconcilePath)

    local pathTable = Utils:ReconcilePath(toReconcile, reconcilePath)
    pathTable[lastKey] = value
end

function Utils:DoesPlayerHaveVIP(player: Players, products: {}?)
    local products = products or {}
    local productId = Products.List["VipGamepass"] and Products.List["VipGamepass"] or 1628104885
    if products.VipGamepass or self:CheckUserGamepass(player, productId) then
        return true
    end
end

function Utils:CheckUserGamepass(player: Player, gamepassId: number)
    local success, result = pcall(function()
        return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gamepassId)
    end)
    if success and result then
        return true
    end
end

function Utils:Emit(Part: any)
    local emitList = Part:GetDescendants()
    table.insert(emitList, Part)

    for _, any: ParticleEmitter in emitList do
        if any:IsA("ParticleEmitter") then
            local emitDelay = any:GetAttribute("EmitDelay") or 0
            local emitCount = any:GetAttribute("EmitCount") or 1
            local emitDuration = any:GetAttribute("EmitDuration") or 0

            task.spawn(function()
                task.wait(emitDelay)

                if emitDuration > 0 then
                    self:Toggle(any)
                else
                    any:Emit(emitCount)
                end
            end)
        end
    end

    return Part
end

function Utils:Toggle(Part: any, value: boolean, duration: number)
    local emitList = Part:GetDescendants()
    table.insert(emitList, Part)

    for _, any: ParticleEmitter in emitList do
        if any:IsA("ParticleEmitter") then
            any.Enabled = value

            if duration then
                self:wait(duration)
                any.Enabled = not value
            end
        end
    end

    return Part
end

function Utils:CastVFX(object: BasePart | Model, cframe: CFrame, lifeTime: number): BasePart | Model
    local newObject = object:Clone()
    newObject.Parent = game.Workspace.CurrentCamera
    newObject:PivotTo(cframe)
    Utils:LockObject(newObject)

    self:Emit(newObject)
    DebrisService:AddItem(newObject, lifeTime or 5)

    return newObject
end

function Utils:SpawnVFX(object: BasePart | Model, cframe: CFrame, lifeTime: number?): BasePart | Model
    local newObject = object:Clone()
    newObject.Parent = game.Workspace.CurrentCamera
    newObject:PivotTo(cframe)
    Utils:LockObject(newObject)

    DebrisService:AddItem(newObject, lifeTime or 5)

    return newObject
end

function Utils:SetCollisionGroup(instance: any, group: string)
    assert(PhysicsService:IsCollisionGroupRegistered(group) or not RunService:IsRunning(), `{group} not registered!`)

    if instance:IsA("BasePart") then
        instance.CollisionGroup = group
    end
    for _, descendant in instance:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.CollisionGroup = group
        end
    end
end

function Utils:ConvertSecondsToString(seconds: number)
    local function format(int)
        return string.format("%02i", int)
    end

    local minutes = (seconds - seconds % 60) / 60
    seconds = seconds - minutes * 60

    local hours = (minutes - minutes % 60) / 60
    minutes = minutes - hours * 60

    return format(minutes) .. ":" .. format(seconds)
end

function Utils:GetAmountText(amount: number?)
    if not amount then
        return "0"
    end
    amount = math.floor(tonumber(amount) or 0) -- remove decimals by flooring
    local str = tostring(amount)
    local int = string.reverse(str):gsub("(%d%d%d)", "%1,")
    int = string.reverse(int):gsub("^,", "")
    return int
end

function Utils:VerifyString(value: string, length: number?): boolean
    length = length or 255

    if not value then
        return false
    end
    if typeof(value) ~= "string" then
        return false
    end
    if not tostring(value) then
        return false
    end
    if not utf8.len(value) then
        return false
    end
    if utf8.len(value) > length then
        return false
    end
    if string.find(value, "[%c]") then
        return false
    end

    return true
end

function Utils:VerifyNumber(value: unknown, min: number?, max: number?, integer: boolean?): boolean
    local min = min or -math.huge
    local max = max or math.huge
    local value = tonumber(value)

    if not value or value ~= value then
        return false
    end

    if integer and math.floor(value) ~= value then
        return false
    end

    if value < min or value > max then
        return false
    end

    if not math.isfinite(value) then
        warn("Value can't be infinite!")
        return false
    end

    return true
end

function Utils:GetDictLength(dict: {}?): number
    local dict = dict or {}
    local count = 0
    for _ in dict do
        count += 1
    end
    return count
end

function Utils:TagModel(Model: Model | Part, TagName: string)
    Model:AddTag(TagName)
    for _, part in Model:GetDescendants() do
        if part:IsA("BasePart") then
            part:AddTag(TagName)
        end
    end
end

function Utils:GetMousePosition(
    player: Player,
    UserInputService: UserInputService,
    camera: Camera,
    params: RaycastParams?,
    properties: {}
)
    local mousePosition = UserInputService:GetMouseLocation()
    if not mousePosition then
        return
    end

    local SELECTED_RANGE = 500
    local properties = properties or {}
    local params = params or RaycastParams.new()
    local unitRay = camera:ViewportPointToRay(mousePosition.X, mousePosition.Y)
    local rayResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * SELECTED_RANGE, params)

    -- If we hit something, use that point
    if rayResult then
        if player and player.Character and player.Character.PrimaryPart then
            local distance = (player.Character.PrimaryPart.Position - rayResult.Instance.Position).Magnitude
            if distance > 1000 then
                return
            end
        end

        local rayPosition = rayResult.Position
        if properties.OffsetDistance then
            local pointingDirection =
                CFrame.lookAt(rayPosition, Vector3.new(unitRay.Origin.X, rayPosition.Y, unitRay.Origin.Z))
            rayPosition = rayPosition + pointingDirection.LookVector * properties.OffsetDistance
        end
        return rayPosition, rayResult
    end

    -- If we hit nothing, return a point at max range along the mouse's direction
    local fallbackPosition = unitRay.Origin + unitRay.Direction * SELECTED_RANGE
    return fallbackPosition, nil
end

function Utils:Push(parent: BasePart, velocity: Vector3, maxForce: Vector3, duration: number)
    if not parent then
        return
    end
    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = maxForce
    bodyVelocity.Velocity = velocity
    bodyVelocity.Parent = parent
    DebrisService:AddItem(bodyVelocity, duration)
end

function Utils:AddFolderToCharacter(character: Model, folderName: string, attributes: {}?)
    if not character or character:FindFirstChild(folderName) then
        return
    end

    local folder = Instance.new("Folder")
    folder.Name = folderName
    folder.Parent = character

    local attributes = attributes or {}
    for attribute, value in attributes do
        folder:SetAttribute(attribute, value)
    end
end

function Utils:RemoveFolderFromCharacter(character: Model, folderName: string)
    if not character then
        return
    end

    local folder = character:FindFirstChild(folderName)
    if folder then
        folder:Destroy()
    end
end

function Utils:PlaySound(parent: BasePart, sound: Sound, doNotDestroy: boolean?): Sound
    local newSound = sound:Clone()
    if isClient then
        local soundVolume = Nodes.GET_SETTING_VALUE:InvokeSelf("SoundVolume")
        newSound.Volume *= soundVolume
    end

    newSound.Parent = parent
    newSound:Play()

    if not doNotDestroy then
        DebrisService:AddItem(newSound, (newSound.TimeLength or 10) + 1)
    end

    local rootModel = parent:FindFirstAncestorWhichIsA("Model")
    if parent:HasTag("UnitFollower") or (rootModel and rootModel:HasTag("UnitFollower")) then
        newSound:Destroy()
        return
    end

    return newSound
end

function Utils:PlayEmoteSound(isLocal: boolean?, ...): Sound
    if not isLocal then
        local isEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("OtherEmoteSFXEnabled")
        if not isEnabled then
            return
        end
    end

    local _, template = ...
    local sound = Utils:PlaySound(...)
    if not sound then
        return
    end

    if isClient then
        local baseVolume = template.Volume
        local volumeConnection = Nodes.BIND_SETTING:InvokeSelf("SoundVolume", function(volume: number)
            sound.Volume = baseVolume * volume
        end)
        sound.Destroying:Once(function()
            volumeConnection:Disconnect()
        end)
    end

    -- Track played emote sounds, to stop all active sounds when setting toggled
    if not isLocal then
        emoteSounds[sound] = true

        sound.Destroying:Once(function()
            emoteSounds[sound] = nil
        end)
    end
    return sound
end

function Utils:StopAllEmoteSounds()
    for sound in emoteSounds do
        sound:Destroy()
    end
    table.clear(emoteSounds)
end

function Utils:encodeBase62(num: number): string
    if num == 0 then
        return "0"
    end

    local result = ""

    while num > 0 do
        local remainder = num % BASE
        num = math.floor(num / BASE)

        result = CHARS:sub(remainder + 1, remainder + 1) .. result
    end

    return result
end

function Utils:decodeBase62(str: string): number
    local num = 0

    for i = 1, #str do
        num = num * BASE + lookup[str:sub(i, i)]
    end

    return num
end

function Utils:PlaySoundAt(position: Vector3 | BasePart | Model | CFrame, sound: Sound, doNotDestroy: boolean?): Sound
    local newSound = sound:Clone()
    if isClient then
        local soundVolume = Nodes.GET_SETTING_VALUE:InvokeSelf("SoundVolume")
        newSound.Volume *= soundVolume
    end

    if typeof(position) == "Instance" and position:IsA("BasePart") then
        position = position:GetOrigin().Position
    end
    if typeof(position) == "CFrame" then
        position = position.Position
    end

    local attachment = Instance.new("Attachment")
    attachment.Position = position
    attachment.Parent = workspace
    newSound.Destroying:Once(function()
        attachment:Destroy()
    end)

    newSound.Parent = attachment
    newSound:Play()
    if not doNotDestroy then
        DebrisService:AddItem(newSound, newSound.TimeLength + 1)
    end

    return newSound
end

function Utils:SimpleRoll(chanceTable: { [string]: number }, seed: number?)
    local random = Random.new(seed)

    local total = 0
    for _, weight in chanceTable do
        total += weight
    end

    local roll = math.min(random:NextNumber() * total, total)
    local cumulative = 0

    for key, weight in chanceTable do
        cumulative += weight
        if roll <= cumulative then
            return key
        end
    end
end

function Utils:DisableMovement(inputBindings: { string }?)
    return Nodes.DISABLE_CHARACTER_MOVEMENT:InvokeSelf(inputBindings)
end

function Utils:SetWalkSpeed(character: Model, speed: number, revertSpeed: number?)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return function() end
    end

    local originalSpeed = revertSpeed or humanoid.WalkSpeed
    humanoid.WalkSpeed = speed

    return function()
        if humanoid.Parent then
            humanoid.WalkSpeed = originalSpeed
        end
    end
end

function Utils:ApplyForceToCharacter(character: Model, forcePosition: Vector3, force: number)
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end
    self:Push(root, (root.Position - forcePosition).Unit * force, Vector3.new(100000, 10, 100000), 0.1)
end

local BaseAnimatorPriorities = {
    ["Animator"] = 0,
    ["Humanoid"] = 2,
    ["AnimationController"] = 2
}

function Utils.IsAnimator(_self: unknown, animator: unknown): boolean
    if typeof(animator) ~= "Instance" then
        return false
    end

    if animator:IsA("Humanoid") then
        return true
    end
    if animator:IsA("AnimationController") then
        return true
    end
    if animator:IsA("Animator") then
        return true
    end

    return false
end

function Utils.GetDepth(_self: unknown, obj: Instance?, parent: Instance?): number
    local current = obj
    local depth = 0

    while current and current ~= parent do
        current = current.Parent
        depth += 1

        if current == game then
            return math.huge
        end
    end

    return depth
end

-- Per-model animation cache: one animator lookup and one AnimationTrack per (model,
-- animation). Weak keys plus a Destroying hook keep entries from outliving their models.
local ModelAnimationCache = setmetatable({}, { __mode = "k" }) :: any

local function getModelAnimationCache(model: Model)
    local cache = ModelAnimationCache[model]
    if not cache then
        cache = {
            Animator = nil,
            Tracks = {},
            TracksAnimator = nil
        }
        ModelAnimationCache[model] = cache

        model.Destroying:Once(function()
            for _, animationTrack in cache.Tracks do
                animationTrack:Destroy()
            end
            table.clear(cache)
            ModelAnimationCache[model] = nil
        end)
    end
    return cache
end

function Utils.FindAnimator(
    self: {
        GetDepth: typeof(Utils.GetDepth),
        IsAnimator: typeof(Utils.IsAnimator)
    },
    model: Model
): (AnimationController | Animator | Humanoid)?
    local cache = getModelAnimationCache(model)
    local cachedAnimator = cache.Animator
    if cachedAnimator and cachedAnimator:IsDescendantOf(model) then
        return cachedAnimator
    end
    cache.Animator = nil

    local animators = {}

    for _, obj in model:GetDescendants() do
        if self:IsAnimator(obj) then
            table.insert(animators, obj)
        end
    end

    if #animators > 1 then
        table.sort(animators, function(a, b)
            local priorityA = a:GetAttribute("Priority") or self:GetDepth(a, model) or 0
            priorityA += (BaseAnimatorPriorities[a.ClassName] or 0)

            local priorityB = b:GetAttribute("Priority") or self:GetDepth(b, model) or 0
            priorityB += (BaseAnimatorPriorities[b.ClassName] or 0)

            return priorityA < priorityB
        end)
    end
    cache.Animator = animators[1]
    return animators[1]
end

function Utils:PreloadAnimationsAsync(animations: { Animation }, maxTime: number?)
    local maxTime = maxTime or 5
    local startTime = os.clock()
    local progress = 0

    local rig = script.Rig:Clone()
    rig.Parent = game.Workspace.CurrentCamera
    rig:PivotTo(CFrame.new(0, 10_000, 0))

    for _, animation in animations do
        task.spawn(function()
            local animator = self:FindAnimator(rig)
            local animationTrack = animator:LoadAnimation(animation)

            repeat
                animationTrack:Play()
                animationTrack:Stop()
                task.wait()
            until animationTrack.Length > 0
            progress += 1
        end)
    end

    while progress < #animations and os.clock() - startTime < maxTime do
        task.wait()
    end

    rig:Destroy()
end

function Utils.PlayAnimation(
    self: {
        FindAnimator: typeof(Utils.FindAnimator),
        GetDepth: typeof(Utils.GetDepth),
        IsAnimator: typeof(Utils.IsAnimator)
    },
    model: Model,
    animation: Animation | string,
    priority: Enum.AnimationPriority?,
    looped: boolean?,
    alwaysPlay: boolean?,
    loadOnly: boolean?
): AnimationTrack?
    if RunService:IsServer() then
        warn("PLAYED ANIMATION ON SERVER!!!")
        Nodes.START_PLAYER_ANIMATION:FireAllClients(model, animation, priority, looped)
        return nil
    end

    local animator = self:FindAnimator(model)
    if not animator then
        return
    end

    -- Reuse one AnimationTrack per (model, animation). Loading a fresh track on every
    -- call leaks tracks on the Animator and stacks looped playback, which degrades
    -- performance the longer a session runs.
    local cache = getModelAnimationCache(model)
    if cache.TracksAnimator ~= animator then
        for _, track in cache.Tracks do
            track:Destroy()
        end
        cache.TracksAnimator = animator
        table.clear(cache.Tracks)
    end

    local animationTrack: AnimationTrack = cache.Tracks[animation]
    if not animationTrack then
        animationTrack = animator:LoadAnimation(animation)
        cache.Tracks[animation] = animationTrack
        animationTrack.Destroying:Once(function()
            if not cache.Tracks then
                return
            end
            if cache.Tracks[animation] == animationTrack then
                cache.Tracks[animation] = nil
            end
        end)
    end

    local requestedPlayer = Players:GetPlayerFromCharacter(model)
    local localPlayer = game.Players.LocalPlayer

    if not alwaysPlay and (requestedPlayer and localPlayer and requestedPlayer ~= localPlayer) then
        return animationTrack
    end

    animationTrack.Priority = priority or Enum.AnimationPriority.Action
    animationTrack.Looped = if looped == nil then animationTrack.Looped else looped

    if not loadOnly then
        if animationTrack.IsPlaying then
            if not animationTrack.Looped then
                -- Re-triggered one-shot: restart from the beginning like a freshly loaded
                -- track would have
                animationTrack.TimePosition = 0
            end
        else
            animationTrack:Play()
        end
    end

    return animationTrack
end

function Utils:StopAllAnimations(model: Model)
    local animator = self:FindAnimator(model)
    if not animator then
        return
    end

    for _, track: AnimationTrack in animator:GetPlayingAnimationTracks() do
        track:Stop()
    end
end

function Utils:ToggleShadows(object: any, value: boolean)
    if object:IsA("BasePart") then
        object.CastShadow = value
    end

    for i, part: BasePart in object:GetDescendants() do
        if part:IsA("BasePart") then
            part.CastShadow = value
        end
    end
end

export type TransparencyResult = {
    [any]: {
        Property: string,
        Value: any
    }
}

function Utils:MakeTransparent(model: Model): TransparencyResult
    local result = {}
    for k, v in model:GetDescendants() do
        if v:IsA("BasePart") or v:IsA("Decal") or v:IsA("Texture") then
            if v.Transparency == 1 then
                continue
            end
            result[v] = {
                Property = "Transparency",
                Value = v.Transparency
            }
            v.Transparency = 1
        end

        if v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") then
            if not v.Enabled then
                continue
            end
            result[v] = {
                Property = "Enabled",
                Value = v.Enabled
            }
            v.Enabled = false
        end
    end
    return result
end

function Utils:ShowModel(model: Model)
    for k, v in model:GetDescendants() do
        if v:IsA("BasePart") or v:IsA("Decal") or v:IsA("Texture") then
            v.Transparency = 0
        end
    end
end

function Utils:ResetTransparency(result: TransparencyResult)
    for obj, data in result do
        obj[data.Property] = data.Value
    end
    table.clear(result)
end

-- Blur, DoF, Billboards
function Utils:DisableEffects(blacklist: {}?): { Instance }
    local toReset = {}
    local classesToDisable = {
        "BlurEffect",
        "DepthOfFieldEffect",
        "BillboardGui"
    }

    for _, effect in game.Lighting:GetChildren() do
        if table.find(classesToDisable, effect.ClassName) and effect.Enabled then
            effect.Enabled = false
            table.insert(toReset, effect)
        end
    end

    for _, obj: Part in game.Workspace:GetDescendants() do
        if table.find(classesToDisable, obj.ClassName) and obj.Enabled then
            obj.Enabled = false
            table.insert(toReset, obj)
        end
    end

    return toReset
end

function Utils:DisableBillboards(): () -> nil
    local list = {}
    for _, obj: BillboardGui in game:QueryDescendants("BillboardGui") do
        if obj:IsA("BillboardGui") and obj.Enabled then
            obj.Enabled = false
            table.insert(list, obj)
        end
    end

    local connection = game.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("BillboardGui") and descendant.Enabled then
            descendant.Enabled = false
            table.insert(list, descendant)
        end
    end)

    return function()
        connection:Disconnect()
        connection = nil
        for _, obj in list do
            if not obj or not obj.Parent then
                continue
            end
            obj.Enabled = true
        end
        table.clear(list)
    end
end

-- Blur, DoF, Billboards
function Utils:EnableEffects(list: { Instance })
    for i, v in list do
        v.Enabled = true
    end
end

function Utils:MakeHeadTransparent(model: Model)
    local unitHead = model:FindFirstChild("Head")
    if not unitHead then
        return
    end

    local cleanUpList = {}

    if unitHead.Transparency == 0 then
        unitHead.Transparency = 1
        table.insert(cleanUpList, unitHead)
    end

    for i, v: Part in unitHead:GetDescendants() do
        if (v:IsA("BasePart") or v:IsA("Decal")) and v.Transparency == 0 then
            v.Transparency = 1
            table.insert(cleanUpList, v)
        end
    end

    local toProccess = {}
    for _, obj in model:GetDescendants() do
        if obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D") then
            if not obj.Part0 or not obj.Part1 then
                continue
            end
            if not obj.Part0:IsA("BasePart") or not obj.Part1:IsA("BasePart") then
                continue
            end

            if obj.Part0 == unitHead then
                table.insert(toProccess, obj.Part1)
            end

            if obj.Part1 == unitHead then
                table.insert(toProccess, obj.Part0)
            end
        end
    end

    for _, part: BasePart in toProccess do
        if part.Transparency == 1 then
            continue
        end

        table.insert(cleanUpList, part)
        part.Transparency = 1
    end

    return cleanUpList
end

-- i HATE this shit, it works tho
function Utils:MakeDescendantsTransparent(model: Model, part: BasePart): {}
    local cleanUpList = {}

    if part.Transparency == 0 then
        part.Transparency = 1
        table.insert(cleanUpList, part)
    end

    for i, v: Part in part:GetDescendants() do
        if (v:IsA("BasePart") or v:IsA("Decal")) and v.Transparency == 0 then
            v.Transparency = 1
            table.insert(cleanUpList, v)
        end
    end

    for _, obj in model:GetDescendants() do
        if obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("Motor6D") then
            if part ~= model.PrimaryPart and (obj.Part0 == model.PrimaryPart or obj.Part1 == model.PrimaryPart) then
                continue
            end

            if part.Name ~= "Torso" and (obj.Part0.Name == "Torso" or obj.Part1 == "Torso") then
                continue
            end

            if obj.Part0 == part or obj.Part1 == part then
                if obj.Part1.Transparency == 0 then
                    table.insert(cleanUpList, obj.Part1)
                    obj.Part1.Transparency = 1
                end

                if obj.Part0.Transparency == 0 then
                    table.insert(cleanUpList, obj.Part0)
                    obj.Part0.Transparency = 1
                end
            end
        end
    end

    return cleanUpList
end

function Utils:ArrayToDictionary(tbl: {}): { [string]: any }
    local source = table.clone(tbl)
    local output = {}

    for index, value in source do
        output[tostring(index)] = value
    end

    return output
end

function Utils:GetPositionFrontOfPosition(position: CFrame, offset: number, filter: {}?)
    local raycastParams = RaycastParams.new()
    raycastParams.ExcludeInstances = filter or {}

    local raycast = workspace:Raycast(position.Position, position.LookVector * offset, raycastParams)
    if not raycast then
        return position * CFrame.new(0, 0, -offset)
    end
    return position.Rotation + raycast.Position
end

-- function Utils:GetPositionOnGround(position: Vector3, filter: {}?, filterType:
-- Enum.RaycastFilterType?, collisiongGroup: string?, offset: Vector3?): (Vector3,
-- BasePart) local raycastParams = RaycastParams.new()
-- raycastParams.FilterDescendantsInstances = {table.unpack(filter or {})}
-- raycastParams.FilterType = filterType or Enum.RaycastFilterType.Exclude
-- raycastParams.CollisionGroup = collisiongGroup or "Default"

--  local offset = offset or Vector3.zero local rayPosition = position + offset

--  local raycast = workspace:Raycast(rayPosition, Vector3.new(0, -100, 0), raycastParams)
--  if raycast then return raycast.Position, raycast.Instance end return position end

function Utils:GetPositionOnGround(
    position: Vector3,
    includeList: {}?,
    excludeList: {}?,
    offset: Vector3?
): (Vector3, BasePart)
    if includeList and typeof(includeList) ~= "table" then
        includeList = { includeList }
    end

    if excludeList and typeof(excludeList) ~= "table" then
        excludeList = { excludeList }
    end

    local raycastParams = RaycastParams.new()
    raycastParams.IncludeInstances = includeList
    raycastParams.ExcludeInstances = excludeList

    local offset = offset or Vector3.zero
    local rayPosition = position + offset

    local raycast = workspace:Raycast(rayPosition, Vector3.new(0, -100, 0), raycastParams)
    if raycast then
        return raycast.Position, raycast.Instance
    end
    return position
end

function Utils:MakeNonCollideable(model: Model)
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.Massless = true
        end
    end
end

function Utils:Weld(model: Model | BasePart, part: BasePart, offset: CFrame): Model | BasePart
    local primaryPart = nil
    local offset = offset or CFrame.new()
    model.Parent = game.Workspace.CurrentCamera

    if model:IsA("Model") then
        model:PivotTo(part.CFrame * offset)
        primaryPart = model.PrimaryPart
    else
        model.CFrame = part.CFrame * offset
        primaryPart = model
    end

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = part
    weld.Part1 = primaryPart
    weld.Parent = model

    return model
end

function Utils:LockObject(obj: BasePart)
    if obj:IsA("BasePart") then
        obj.CanCollide = false
        obj.CanQuery = false
        obj.CanTouch = false

        obj.CastShadow = false
        obj.Transparency = 1

        obj.Massless = true
        obj.Anchored = true
    end

    for _, descendant in obj:GetDescendants() do
        if not descendant:IsA("BasePart") then
            continue
        end

        descendant.CanCollide = false
        descendant.CanQuery = false
        descendant.CanTouch = false

        descendant.CastShadow = false
        descendant.Transparency = 1

        descendant.Massless = true
        descendant.Anchored = true
    end
end

function Utils:OptimizeHumanoid(Model: Model | Humanoid)
    local humanoid = Model:IsA("Humanoid") and Model or Model:FindFirstChild("Humanoid", true)
    if not humanoid then
        return
    end

    humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)

    humanoid.AutoRotate = false
    humanoid.WalkSpeed = 0
    humanoid.JumpPower = 0
    humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

function Utils:ResetHumanoid(humanoid: Humanoid, walkSpeed: number?, jumpPower: number?)
    if not humanoid or not humanoid.Parent then
        return
    end

    for _, stateType in
        {
            Enum.HumanoidStateType.FallingDown,
            Enum.HumanoidStateType.Running,
            Enum.HumanoidStateType.Climbing,
            Enum.HumanoidStateType.Jumping,
            Enum.HumanoidStateType.Seated,
            Enum.HumanoidStateType.PlatformStanding,
            Enum.HumanoidStateType.GettingUp,
            Enum.HumanoidStateType.Dead,
            Enum.HumanoidStateType.Swimming
        }
    do
        humanoid:SetStateEnabled(stateType, true)
    end

    humanoid.AutoRotate = true
    if walkSpeed then
        humanoid.WalkSpeed = walkSpeed
    end
    if jumpPower then
        humanoid.JumpPower = jumpPower
    end
    humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

function Utils:GetArrayOfModels(baseParts: { BasePart }): { [Model]: CFrame }
    local result = {}
    for _, part in baseParts do
        local rootModel = part.Parent:HasTag("Unit")
        if rootModel and not table.find(result, rootModel) then
            table.insert(result, rootModel)
        end
    end
    return result
end

export type DataStoreRequestParams = {
    RequestType: Enum.DataStoreRequestType,
    MaxWait: number?,
    Thread: boolean?,
    MaxRepeats: number?,
    RepeatDelay: number?,
    Blockoff: number?,
    OnCallbackFailed: ((errorMessage: any) -> ())?
}

type DataStoreBudget = {
    read GetRequestBudgetForRequestType: (DataStoreBudget, Enum.DataStoreRequestType) -> number
}
type CloudBudgetServices = { read DataStoreService: DataStoreBudget }

function Utils:CanDisplayUnitEffect(unitReplica: {}): boolean
    local localPlayer = game.Players.LocalPlayer
    local replicaData = unitReplica.Data or {}

    if RunService:IsServer() or not localPlayer then
        return false
    end

    if Nodes.GET_SETTING_VALUE:InvokeSelf("OwnUnitVFXEnabled") and replicaData.Owner == localPlayer then
        return true
    end

    if Nodes.GET_SETTING_VALUE:InvokeSelf("OtherUnitVFXEnabled") and replicaData.Owner ~= localPlayer then
        return true
    end

    return false
end

function Utils:CanDisplayEnemyEffect(unitReplica: {}): boolean
    local localPlayer = game.Players.LocalPlayer
    local replicaData = unitReplica.Data or {}

    if RunService:IsServer() or not localPlayer then
        return false
    end

    if Nodes.GET_SETTING_VALUE:InvokeSelf("DisplayEnemyEffects") then
        return true
    end

    return false
end

-- Datastore request pacing: exponential backoff with full jitter, throttle-aware delays,
-- and a per-type write gate so parallel coroutines can't race the same per-server write
-- budget (StandardWriteGameServerThrottled protection).
local THROTTLE_BASE_DELAY = 8
local RETRY_MAX_DELAY = 30

-- Only one in-flight request per write-type at a time, with minimum spacing
local DatastoreGateSpacing = {
    [Enum.DataStoreRequestType.SetIncrementAsync] = 0.3,
    [Enum.DataStoreRequestType.UpdateAsync] = 0.3,
    [Enum.DataStoreRequestType.SetIncrementSortedAsync] = 0.3,
    [Enum.DataStoreRequestType.GetSortedAsync] = 0.35
}
local DatastoreGates = {}

function Utils:IsThrottleError(err: any): boolean
    local text = string.lower(tostring(err))
    return string.find(text, "throttle", 1, true) ~= nil
        or string.find(text, "too many", 1, true) ~= nil
        or string.find(text, "429", 1, true) ~= nil
        or string.find(text, "request limit", 1, true) ~= nil
end

-- Exponential backoff with full jitter; throttle errors wait much longer
function Utils:GetRetryDelay(attempt: number, repeatDelay: number?, blockoff: number?, lastError: any): number
    local base = (repeatDelay or 1) * (blockoff or 2) ^ (attempt - 1)
    if lastError ~= nil and self:IsThrottleError(lastError) then
        base = math.max(base, THROTTLE_BASE_DELAY * attempt)
    end
    return math.min(base, RETRY_MAX_DELAY) * (0.5 + math.random())
end

local function acquireDatastoreGate(requestType)
    local spacing = DatastoreGateSpacing[requestType]
    if not spacing then
        return nil
    end

    local gate = DatastoreGates[requestType]
    if not gate then
        gate = { NextTicket = 0, NowServing = 0, LastAt = 0 }
        DatastoreGates[requestType] = gate
    end

    local ticket = gate.NextTicket
    gate.NextTicket += 1

    while gate.NowServing ~= ticket do
        task.wait(0.05)
    end

    local sinceLast = os.clock() - gate.LastAt
    if sinceLast < spacing then
        task.wait(spacing - sinceLast + math.random() * 0.1)
    end

    return gate
end

local function releaseDatastoreGate(gate)
    if not gate then
        return
    end
    gate.LastAt = os.clock()
    gate.NowServing += 1
end

-- Waits for datastore budget before every attempt, serializes write-type requests through
-- a paced gate, retries the callback with exponential backoff + jitter and returns
-- (success, callbackResult). With `Thread = true` returns the running thread.
function Utils:RetryDatastoreRequest(callback, params: DataStoreRequestParams)
    if not RunService:IsServer() then
        return false, nil
    end
    if not params or not next(params) then
        return false, nil
    end

    -- CloudServices imports Utils during initialization; this back-reference is lazy.
    const cloudServices: CloudBudgetServices = require(game.ServerStorage.Modules.CloudServices) :: any
    local DataStoreService = cloudServices.DataStoreService

    local maxWait = params.MaxWait or 30
    local startTime = os.clock()

    local function waitForBudget(): boolean
        while DataStoreService:GetRequestBudgetForRequestType(params.RequestType) <= 0 do
            if maxWait and os.clock() - startTime > maxWait then
                return false
            end
            task.wait(0.15 + math.random() * 0.2)
        end
        return true
    end

    local function run(): (boolean, any)
        if not callback then
            return waitForBudget(), nil
        end

        local maxAttempts = params.MaxRepeats or 3
        local repeatDelay = params.RepeatDelay or 1
        local blockoff = params.Blockoff or 2
        local success, result = false, nil

        for attempt = 1, maxAttempts do
            -- Queue slot first, budget second: the budget check must happen right before
            -- the call (a pre-queue check goes stale), and when budget refills only one
            -- queued write fires per spacing instead of the herd
            local gate = acquireDatastoreGate(params.RequestType)
            if not waitForBudget() then
                releaseDatastoreGate(gate)
                break
            end

            success, result = pcall(callback)
            releaseDatastoreGate(gate)

            if success then
                return true, result
            end

            if params.OnCallbackFailed then
                task.spawn(params.OnCallbackFailed, result)
            end
            if attempt < maxAttempts then
                task.wait(Utils:GetRetryDelay(attempt, repeatDelay, blockoff, result))
            end
        end

        return false, result
    end

    if params.Thread then
        return task.spawn(run)
    end
    return run()
end

export type RetryParams = {
    MaxRepeats: number?,
    RepeatDelay: number?,
    Blockoff: number?,
    OnCallbackFailed: ((errorMessage: string) -> nil)?,
    OnCallbackSucceed: ((callbackResult: any?) -> nil)?
}

function Utils:RetryUntilSuccessAsync(callback, params: RetryParams?): thread
    local params = params or {}
    local success, result = false, nil
    local repeats = 0
    local maxRepeats = params.MaxRepeats or 5
    local repeatDelay = params.RepeatDelay or 2

    local thread = task.spawn(function()
        while repeats < maxRepeats and not success do
            repeats += 1
            success, result = pcall(callback)
            if success then
                break
            end
            if repeats < maxRepeats then
                task.wait(Utils:GetRetryDelay(repeats, repeatDelay, params.Blockoff, result))
            end
        end

        if success and params.OnCallbackSucceed then
            params.OnCallbackSucceed(result)
        end

        if not success and params.OnCallbackFailed then
            params.OnCallbackFailed(result)
        end
    end)

    return thread
end

function Utils:Transition(duration: number?, style: string?, params: {}?, gradient: ColorSequence?): () -> nil
    local params = params or {}
    local promptId = HTTP:GenerateGUID(false)

    Nodes.PROMPT_SCREEN_TRANSITION:Fire({
        Style = style,
        Duration = duration,
        QueueData = params,
        Gradient = gradient
    }, promptId)
    return function()
        Nodes.PROMPT_CLOSE:Fire(promptId)
    end
end

function Utils:DisplayObtainedRewardSlots(rewards: {}, isUnsorted: boolean?, promptId: string?): () -> nil
    local promptId = promptId or HTTP:GenerateGUID(false)

    Nodes.PROMPT_OBTAINED_REWARD_SLOTS:Fire(rewards, isUnsorted, promptId)
    return function()
        Nodes.PROMPT_CLOSE:Fire(promptId)
    end
end

function Utils:DisplayObtainedRewards(rewards: {}, isUnsorted: boolean?, promptId: string?): () -> nil
    local promptId = promptId or HTTP:GenerateGUID(false)

    Nodes.PROMPT_OBTAINED_REWARDS:Fire(rewards, isUnsorted, promptId)
    return function()
        Nodes.PROMPT_CLOSE:Fire(promptId)
    end
end

function Utils:DisplaySummonResult(rewards: {}, isUnsorted: boolean?, promptId: string?): () -> nil
    local isFastSummon = Nodes.GET_SETTING_VALUE:InvokeSelf("FastSummon")

    if isFastSummon then
        return self:DisplayObtainedRewardSlots(rewards, isUnsorted, promptId)
    end

    return self:DisplayObtainedRewards(rewards, isUnsorted, promptId)
end

function Utils:RetryUntilSuccess(callback, params: RetryParams?): (boolean, any)
    local params = params or {}
    local success, result = false, nil
    local repeats = 0
    local maxRepeats = params.MaxRepeats or 5
    local repeatDelay = params.RepeatDelay or 1

    while repeats < maxRepeats and not success do
        repeats += 1
        success, result = pcall(callback)
        if success then
            break
        end
        if repeats < maxRepeats then
            task.wait(Utils:GetRetryDelay(repeats, repeatDelay, params.Blockoff, result))
        end
    end

    if success and params.OnCallbackSucceed then
        params.OnCallbackSucceed(result)
    end

    if not success and params.OnCallbackFailed then
        params.OnCallbackFailed(result)
    end

    return success, result
end

function Utils:RetryUntilResult(callback, params: RetryParams?): (boolean, any)
    local params = params or {}
    local success, result = false, nil
    local repeats = 0
    local maxRepeats = params.MaxRepeats or 5
    local repeatDelay = params.RepeatDelay or 1

    while repeats < maxRepeats and not success and not result do
        repeats += 1
        success, result = pcall(callback)
        if success and result ~= nil then
            break
        end
        if repeats < maxRepeats then
            task.wait(Utils:GetRetryDelay(repeats, repeatDelay, params.Blockoff, if success then nil else result))
        end
    end

    if success and params.OnCallbackSucceed then
        params.OnCallbackSucceed(result)
    end

    if not success and params.OnCallbackFailed then
        params.OnCallbackFailed(result)
    end

    return success, result
end

function Utils:RetryUntilResultAsync(callback, params: RetryParams?): thread
    local params = params or {}
    local success, result = false, nil
    local repeats = 0
    local maxRepeats = params.MaxRepeats or 5
    local repeatDelay = params.RepeatDelay or 1

    local thread = task.spawn(function()
        while repeats < maxRepeats and not success and not result do
            repeats += 1
            success, result = pcall(callback)
            if success and result ~= nil then
                break
            end
            if repeats < maxRepeats then
                task.wait(Utils:GetRetryDelay(repeats, repeatDelay, params.Blockoff, if success then nil else result))
            end
        end

        if success and params.OnCallbackSucceed then
            params.OnCallbackSucceed(result)
        end

        if not success and params.OnCallbackFailed then
            params.OnCallbackFailed(result)
        end
    end)

    return thread
end

-- TODO add safe delays, so when game restart it clean this up rn we can just add this to
-- game/unit/enemy maid manually
function Utils:GetDelayedAction(actionId: string)
    return DelayedThreads[actionId]
end

function Utils:SafeRequire(module: ModuleScript): any
    if not module:IsA("ModuleScript") then
        warn(`Invalid argument #1: expected ModuleScript, got {typeof(module)}`)
        return
    end

    local success, result = pcall(require, module)
    if not success then
        warn(result)
        return
    end

    return result
end

function Utils:RemoveFromArray(array: {}, value: any): {}
    local index = table.find(array, value)
    if index then
        table.remove(array, index)
    end
    return array
end

-- Return copy of passed array but sorted
function Utils:SortAlphabetically(array: { string }): { string }
    local newArray = table.clone(array)
    table.sort(newArray, function(a, b)
        return tostring(a):lower() < tostring(b):lower()
    end)
    return newArray
end

function Utils:CancleDelayedAction(actionId: string)
    local delayedAction = self:GetDelayedAction(actionId)
    if delayedAction then
        pcall(task.cancel, delayedAction)
        DelayedThreads[actionId] = nil
    end
end

function Utils:ToggleTrail(model: Model, state: boolean)
    for i, v in model:GetDescendants() do
        if v:IsA("Trail") then
            v.Enabled = state
        end
    end
end

function Utils:DelayAction(actionId: string, duration: number, callback: any, overwrite: boolean?)
    local delayedAction = self:GetDelayedAction(actionId)

    if delayedAction and overwrite then
        self:CancleDelayedAction(actionId)
    elseif delayedAction then
        return
    end

    local function cleanUp()
        self:CancleDelayedAction(actionId)
    end

    DelayedThreads[actionId] = task.delay(duration, function()
        callback()
        cleanUp()
    end)

    return cleanUp
end

return Utils
