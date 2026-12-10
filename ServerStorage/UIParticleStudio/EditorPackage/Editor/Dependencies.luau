-- The authoring package can live anywhere, including ServerStorage.
local Package = game:GetService("ReplicatedStorage"):WaitForChild("FusionPackage")
local Dependencies = { Fusion = require("@packages/Fusion") }

function Dependencies.GetUIParticles()
    local components = Package:FindFirstChild("Components")
    local folder = components and components:FindFirstChild("UIParticles")
    local module = folder and folder:FindFirstChild("UIParticles")
    assert(
        module and module:IsA("ModuleScript"),
        "Particle Studio needs ReplicatedStorage.FusionPackage.Components.UIParticles.UIParticles. "
            .. "Import UIParticlesRuntime.rbxmx and place its UIParticles folder under FusionPackage.Components."
    )
    return require(module)
end

function Dependencies.GetGradientBlend()
    local components = Package:WaitForChild("Components")
    local folder = components:WaitForChild("UIParticles")
    local module = folder:FindFirstChild("GradientBlend")
    assert(
        module and module:IsA("ModuleScript"),
        "Update UIParticlesRuntime.rbxmx to install the shared GradientBlend module"
    )
    return require(module)
end

function Dependencies.GetAllocationPolicy()
    local folder = Package:WaitForChild("Components"):WaitForChild("UIParticles")
    local module = folder:FindFirstChild("AllocationPolicy")
    assert(module and module:IsA("ModuleScript"), "Update the UIParticles runtime to install AllocationPolicy")
    return require(module)
end

function Dependencies.GetUILabs()
    -- Install the UI Labs utility package as a ModuleScript named UILabs (or ui-labs)
    -- under ReplicatedStorage. If your dependency has another name, edit this function.
    local storage = game:GetService("ReplicatedStorage")
    local module = storage:FindFirstChild("UILabs", true) or storage:FindFirstChild("ui-labs", true)
    assert(
        module and module:IsA("ModuleScript"),
        "Particle Studio needs the UI Labs utility package in ReplicatedStorage, named UILabs. See ParticleStudio-README."
    )
    return require(module)
end

return Dependencies
