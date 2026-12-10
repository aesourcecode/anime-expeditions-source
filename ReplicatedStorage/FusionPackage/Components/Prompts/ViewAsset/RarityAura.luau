local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local RarityAuras = Assets:WaitForChild("RarityAuras")

local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}

export type Properties = {
    Rarity: Fusion.UsedAs<string>,
    Offset: Fusion.UsedAs<CFrame>?,
    WeldTo: Fusion.UsedAs<Model | BasePart>,
    Scale: Fusion.UsedAs<number>?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local aura = scope:Fallback(scope:ChildOf(RarityAuras, props.Rarity), scope:ChildOf(RarityAuras, "Mythic"))

    return scope:Computed(function(use, scope: typeof(scope))
        local aura = use(aura)
        local follow = use(props.WeldTo)

        if not aura or not follow then
            return
        end

        local output: Instance = aura:Clone()
        if not output:IsA("Model") then
            output = scope:New "Model" {
                PrimaryPart = output,
                [Children] = output
            }
        end

        output.Name = "RarityAura"
        table.insert(scope, output)

        if not output.PrimaryPart then
            output.PrimaryPart = output:FindFirstChildWhichIsA("BasePart", true)
        end

        if not output.PrimaryPart then
            warn("RarityAura has no BasePart")
            return
        end

        local toToggle = Actions.ToggleVFX(output, false)
        scope:Hydrate(output) {
            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local disabled = props.Disabled ~= nil and use(props.Disabled) == true
                if disabled then
                    Actions.ToggleVFX(output, false, toToggle)
                    return
                end

                table.insert(
                    scope,
                    task.delay(0.01, function()
                        Actions.ToggleVFX(output, true, toToggle)

                        local success, result = pcall(Actions.EmitVFX, output)
                        if success then
                            table.insert(scope, result)
                        else
                            warn(result)
                        end
                    end)
                )
            end)
        }

        for _, descendant: Instance in output:GetDescendants() do
            if descendant:IsA("BasePart") then
                descendant.Anchored = true
                descendant.CanCollide = false
                descendant.CanQuery = false
                descendant.CanTouch = false
            elseif descendant:IsA("ParticleEmitter") then
                descendant.LockedToPart = true
                descendant.ZOffset -= 0.5
            end
        end

        local initialScale = output:GetScale()
        if props.Scale ~= nil then
            scope:Observer(props.Scale):onBind(function()
                output:ScaleTo(initialScale * (peek(props.Scale) or 1) * 2)
            end)
        end

        local offset = if props.Offset ~= nil then use(props.Offset) or CFrame.new(0, 0, 1) else CFrame.new(0, 0, 1)

        local function updateCFrame()
            local currentCamera = workspace.CurrentCamera
            if not currentCamera or not follow.Parent then
                return
            end

            local cameraCFrame = currentCamera.CFrame
            local targetPosition = follow:GetPivot().Position
            local offsetPosition = offset.Position
            local cameraToTarget = targetPosition - cameraCFrame.Position
            local targetDepth = cameraToTarget:Dot(cameraCFrame.LookVector)
            local depthOffset = cameraCFrame.LookVector * offsetPosition.Z
            if targetDepth > 1e-6 then
                -- Follow the target's view ray so depth does not shift the aura on
                -- screen.
                depthOffset = cameraToTarget * (offsetPosition.Z / targetDepth)
            end

            local auraPosition = targetPosition
                + cameraCFrame.RightVector * offsetPosition.X
                + cameraCFrame.UpVector * offsetPosition.Y
                + depthOffset

            local facingCFrame =
                CFrame.lookAt(auraPosition, auraPosition - cameraCFrame.LookVector, cameraCFrame.UpVector)
            output:PivotTo(facingCFrame * offset.Rotation)
        end

        updateCFrame()
        table.insert(scope, RunService.PreRender:Connect(updateCFrame))

        return output
    end)
end
