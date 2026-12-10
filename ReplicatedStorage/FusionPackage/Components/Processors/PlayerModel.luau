local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {}
local fetching = {}
local activeSignal: {
    Scope: Fusion.Scope,
    Signal: Utils.Signal,
    DependentCount: number
}

local function getSignal(externalScope: Fusion.Scope)
    if not activeSignal then
        local scope = Fusion.scoped(Fusion)
        local signal = Utils.Signal.new()
        table.insert(scope, signal)

        activeSignal = {
            Scope = scope,
            Signal = signal,
            DependentCount = 0
        }
    end

    activeSignal.DependentCount += 1

    table.insert(externalScope, function()
        activeSignal.DependentCount -= 1

        if activeSignal.DependentCount <= 0 then
            activeSignal.Scope:doCleanup()
            activeSignal = nil :: any
        end
    end)
    return activeSignal.Signal
end

local function optimizeModel(model: Model)
    if not model then
        return
    end

    for _, descendant in model:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.CanCollide = false
            descendant.CanTouch = false
            descendant.CanQuery = false
            descendant.CastShadow = false
        end
    end

    -- Group accessories as a model to make them render in better quality
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    local folder = Instance.new("Folder", model)
    folder.Name = "Accessories"

    for _, accessory: Accessory in humanoid:GetAccessories() do
        local newModel = Instance.new("Model", folder)
        newModel.Name = accessory.Name
        newModel:SetAttribute("AccessoryType", accessory.AccessoryType)

        for _, child in accessory:GetChildren() do
            child.Parent = newModel
        end
        accessory:Destroy()
    end

    local animateScript = model:FindFirstChild("Animate")
    if animateScript then
        animateScript:Destroy()
    end
end

return function(scope: Fusion.Scope, userId: Fusion.UsedAs<number>?)
    local scope = innerScope(scope, Fusion, State, Components)
    local userId = userId or Players.LocalPlayer.UserId

    local output = scope:Value()
    local fetchedSignal = getSignal(scope)
    local currentFetchId

    local function fetchUserId()
        local userId = peek(userId)

        output:set(nil)

        if type(userId) ~= "number" then
            return
        end

        currentFetchId = userId

        if not fetching[userId] then
            fetching[userId] = true

            task.spawn(function()
                -- Getting humanoid description description
                local success, humanoidDescription = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
                if not success then
                    fetching[userId] = nil
                    return
                end

                -- Building model with humanoid description
                local success, playerModel = pcall(
                    Players.CreateHumanoidModelFromDescription,
                    Players,
                    humanoidDescription,
                    Enum.HumanoidRigType.R6
                )
                if not success then
                    fetching[userId] = nil
                    return
                end

                -- Adjusting model
                local rootPart = playerModel:FindFirstChild("HumanoidRootPart")
                if rootPart then
                    playerModel.PrimaryPart = rootPart
                    rootPart.Anchored = true
                end

                local humanoid = playerModel:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                end

                local animateScript = playerModel:FindFirstChild("Animate")
                if animateScript then
                    animateScript:Destroy()
                end

                local animator = humanoid:FindFirstChildOfClass("Animator")
                if animator then
                    for _, track: AnimationTrack in animator:GetPlayingAnimationTracks() do
                        track:Destroy()
                    end
                end

                optimizeModel(playerModel)
                fetchedSignal:Fire(userId, playerModel)
                fetching[userId] = nil
            end)
        end
    end
    if typeof(userId) == "table" then
        table.insert(scope, scope:Observer(userId):onBind(fetchUserId))
    else
        fetchUserId()
    end

    table.insert(
        scope,
        fetchedSignal:Connect(function(fetchedId: number, model: Model)
            if fetchedId == currentFetchId then
                output:set(model)
                currentFetchId = nil
            end
        end)
    )

    return output
end
