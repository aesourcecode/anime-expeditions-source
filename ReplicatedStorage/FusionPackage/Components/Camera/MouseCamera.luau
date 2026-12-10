local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    LockCamera = require(Package.Components.Camera.LockCamera)
}

return function(scope: Fusion.Scope, input: Fusion.UsedAs<CFrame | Vector3>?)
    local scope = innerScope(scope, Fusion, State, Components)

    local viewportSize = scope:ViewportSize()
    local currentCamera = workspace.CurrentCamera
    local input = input or currentCamera.CFrame
    local id = HttpService:GenerateGUID()

    local cframeInput = scope:Computed(function(use, scope: typeof(scope))
        local input = use(input) or CFrame.identity
        local inputType = typeof(input)

        if inputType == "Vector3" then
            input = CFrame.new(input)
        end
        return input
    end)

    scope:LockCamera(input)

    RunService:BindToRenderStep(id, Enum.RenderPriority.Camera.Value + 40, function()
        local mouse = UserInputService:GetMouseLocation()
        local inset = GuiService:GetGuiInset()
        local viewportSize = peek(viewportSize)
        local cframeInput = peek(cframeInput)
        local maxPitchDeg = 1
        local maxYawDeg = 1
        local easingPow = 0

        local m = Vector2.new(mouse.X, mouse.Y - inset.Y)
        local nx = (m.X / viewportSize.X) * 2 - 1
        local ny = -((m.Y / viewportSize.Y) * 2 - 1)

        if easingPow and easingPow > 0 then
            local function curve(v)
                local s = if v < 0 then -1 else 1
                return s * (math.abs(v) ^ easingPow)
            end
            nx, ny = curve(math.clamp(nx, -1, 1)), curve(math.clamp(ny, -1, 1))
        else
            nx, ny = math.clamp(nx, -1, 1), math.clamp(ny, -1, 1)
        end

        local yaw = math.rad(maxYawDeg) * -nx
        local pitch = math.rad(maxPitchDeg) * ny

        currentCamera.CFrame = cframeInput * CFrame.Angles(pitch, yaw, 0)
    end)
    table.insert(scope, function()
        RunService:UnbindFromRenderStep(id)
    end)
end
