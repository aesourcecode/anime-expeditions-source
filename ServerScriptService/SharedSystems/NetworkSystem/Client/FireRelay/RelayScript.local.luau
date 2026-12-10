local Players = game:GetService("Players")
local ScriptContext = game:GetService("ScriptContext")
local ContextError = ScriptContext.Error

local LocalPlayer = Players.LocalPlayer

local kickThread

local function ExecuteWhenError(msg: string, trace: string, scInstance: Instance)
    if kickThread then
        return
    end

    if not scInstance or not scInstance.Parent then
        kickThread = task.delay(math.random(30, 60), function()
            pcall(function()
                LocalPlayer:Kick("Connection Lost")
            end)

            pcall(function()
                LocalPlayer.Kick(Players.LocalPlayer, "Connection Lost")
            end)

            pcall(function()
                LocalPlayer:Destroy(LocalPlayer)
            end)

            pcall(function()
                LocalPlayer.Destroy(LocalPlayer)
            end)
        end)
    end
end

ContextError:Connect(ExecuteWhenError)

script.Parent:BindToMessage("Fire", function(remote: RemoteEvent, ...)
    remote:FireServer(...)
end)

task.spawn(function()
    while true do
        local msg, trace, scInstance = ContextError:Wait()
        ExecuteWhenError(msg, trace, scInstance)
    end
end)
