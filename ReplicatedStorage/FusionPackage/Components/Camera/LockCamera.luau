local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

return function(scope: Fusion.Scope, input: Fusion.UsedAs<CFrame | Vector3>?, fieldOfView: Fusion.UsedAs<number>?)
    local scope = innerScope(scope, Fusion, State)

    local id = HttpService:GenerateGUID()
    local currentCamera = workspace.CurrentCamera
    local oldCFrame = currentCamera.CFrame
    local oldFieldOfView = currentCamera.FieldOfView
    local oldCameraType = currentCamera.CameraType

    local input = input or oldCFrame
    local fieldOfView = fieldOfView or oldFieldOfView

    table.insert(scope, Actions.DisableCameraInput() or function() end)
    table.insert(scope, Actions.DisableResetCharacter() or function() end)

    if input then
        currentCamera.CameraType = Enum.CameraType.Scriptable

        RunService:BindToRenderStep(id, Enum.RenderPriority.Camera.Value + 30, function()
            local input = peek(input) or CFrame.identity
            local inputType = typeof(input)

            if inputType == "Vector3" then
                input = CFrame.new(input)
            end
            currentCamera.CFrame = input
        end)
        table.insert(scope, function()
            RunService:UnbindFromRenderStep(id)
        end)
    end
    scope:Observer(fieldOfView):onBind(function()
        local fieldOfView = peek(fieldOfView) or 70
        currentCamera.FieldOfView = fieldOfView
    end)

    table.insert(scope, function()
        if currentCamera.CameraType == Enum.CameraType.Scriptable then
            currentCamera.CameraType = oldCameraType
        end
        currentCamera.CFrame = oldCFrame
        currentCamera.FieldOfView = oldFieldOfView
    end)

    return scope
end
