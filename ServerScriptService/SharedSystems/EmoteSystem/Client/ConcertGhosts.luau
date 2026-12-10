local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local EmoteRuntime = require(ReplicatedStorage.Shared.EmoteRuntime)
local ConcertRig = require(ReplicatedStorage.Shared.EmoteRuntime.ConcertRig)

-- A streamed model can appear before its attributes, limbs, joint references or Animator.
-- Keep one cancellable worker per ghost and rebuild its context after a partial
-- stream-out.
return function()
    local entries = {}
    local function remove(ghost)
        local entry = entries[ghost]
        if not entry then
            return
        end
        entries[ghost] = nil
        if entry.Context then
            entry.Context:Destroy()
            entry.Context = nil
        end
        if entry.Thread and entry.Thread ~= coroutine.running() then
            pcall(task.cancel, entry.Thread)
        end
    end

    task.spawn(function()
        local folder = workspace:WaitForChild("ConcertPerformances")
        local function add(ghost)
            -- Watch the session's direct models even when their attributes arrive later.
            if not ghost:IsA("Model") or entries[ghost] or not ghost.Parent or ghost.Parent.Parent ~= folder then
                return
            end
            local entry = { RetryAt = 0, Failures = 0 }
            entries[ghost] = entry
            entry.Thread = task.defer(function()
                local assets, definition
                while entries[ghost] == entry and ghost:IsDescendantOf(folder) do
                    local role = ghost:GetAttribute("ConcertRole")
                    local startTime = ghost:GetAttribute("ConcertStartTime")
                    local ready = ghost:GetAttribute("ConcertGhost") == true
                        and type(role) == "number"
                        and role >= 2
                        and role <= 4
                        and role % 1 == 0
                        and type(startTime) == "number"
                        and ConcertRig.IsReady(ghost)
                    if not ready then
                        if entry.Context then
                            entry.Context:Destroy()
                            entry.Context = nil
                        end
                        entry.Failures = 0
                    elseif
                        (not entry.Context or not entry.Context:IsAlive())
                        and os.clock() >= entry.RetryAt
                        and entry.Failures < 3
                    then
                        if not assets then
                            assets = AssetLoader:GetAsset("BrookConcert")
                            definition = assets and EmoteRuntime.GetDefinition("BrookConcert", assets)
                        end
                        -- Asset loading yields; the rig or session may have disappeared
                        -- meanwhile.
                        if entries[ghost] ~= entry or not ghost:IsDescendantOf(folder) then
                            break
                        end
                        if assets and definition and ConcertRig.IsReady(ghost) then
                            entry.Context = EmoteRuntime.Play(definition, {
                                Character = ghost,
                                Assets = assets,
                                Role = role,
                                ExtraData = { ConcertSession = true, StartTime = startTime },
                                OnError = function()
                                    entry.Failures += 1
                                    entry.RetryAt = os.clock() + 1
                                end
                            })
                        else
                            entry.RetryAt = os.clock() + 1
                        end
                    end
                    task.wait(0.1)
                end
                if entries[ghost] == entry then
                    remove(ghost)
                end
            end)
        end
        folder.DescendantAdded:Connect(add)
        folder.DescendantRemoving:Connect(remove)
        for _, descendant in folder:GetDescendants() do
            add(descendant)
        end
        local sync = ReplicatedStorage:WaitForChild("ConcertSync")
        local player = Players.LocalPlayer
        while not player:GetAttribute("NetworkReady") do
            task.wait(0.1)
        end
        sync:FireServer()
    end)
end
