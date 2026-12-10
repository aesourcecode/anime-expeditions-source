-- Optional authoring example, kept with Particle Studio in ServerStorage. Uses the shared
-- renderer and the editor's starter factories/serializer. For client UI, use an exported
-- preset/wrapper or the runtime README example.
local Package = game:GetService("ReplicatedStorage"):WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Presets = require(script.Parent.UIParticlePresets)
local Serialize = require(script.Parent.SerializeParticleConfig)
local UIParticles = require(Package:WaitForChild("Components"):WaitForChild("UIParticles"):WaitForChild("UIParticles"))

return function(
    scope: Fusion.Scope<any>,
    panel: GuiObject,
    textures: {
        Feather: string,
        Sparkle: string,
        Shine: string
    }
)
    -- Values must outlive the component that consumes them.
    local featherConfig = scope:Value(Presets.FeatherSweep(textures.Feather))

    local featherLayer, feathers = UIParticles(scope, {
        Parent = panel,
        Config = featherConfig,
        ZIndex = 20,
        RestartOnChange = true
    })
    local shineLayer, shine = UIParticles(scope, {
        Parent = panel,
        Config = Presets.ShinePulse(textures.Shine),
        ZIndex = 21
    })
    local sparkleLayer, sparkles = UIParticles(scope, {
        Parent = panel,
        Config = Presets.IdleSparkles(textures.Sparkle),
        ZIndex = 22
    })
    shine:Emit(1)

    -- Editor option A: submit complete config data through a Fusion Value. Set a NEW
    -- table. Clone any nested table before changing that nested table.
    local function setFeatherConfig(nextConfig: UIParticles.Config)
        featherConfig:set(nextConfig)
        -- Observer delivery timing depends on your Fusion scheduler. Invoke Play from a
        -- separate Replay action after the new config has been observed.
    end

    -- Editor option B: synchronous changes through the controller. This also gives you
    -- transactional validation via pcall before accepting an edit. Choose either A or B
    -- as the editor's source of truth.
    local function previewDraft(draft: UIParticles.Config): (boolean, any)
        local ok, err = pcall(function()
            feathers:SetConfig(draft, true)
            feathers:Play()
        end)
        return ok, err
    end

    local function replay()
        feathers:Play()
    end

    -- Reconstruct a burst at a chosen age without advancing a live emitter. Resume
    -- afterward with Feathers:SetPaused(false).
    local function scrubBurst(seconds: number)
        feathers:Play()
        feathers:SetPaused(true)
        feathers:Step(math.clamp(seconds, 0, 60))
    end

    -- Output contains constructors for Vector2, UDim2, sequences and ranges. If using
    -- option B, export your accepted draft instead of featherConfig.
    local function exportConfig(): string
        return Serialize(Fusion.peek(featherConfig))
    end

    -- No manual cleanup needed: destroying the supplied scope owns every layer, label,
    -- observer and connection. Destroying the Frame also cleans its inner scope. Set
    -- DestroyOnComplete=true for disposable one-shot layers.
    return {
        Layers = { featherLayer, shineLayer, sparkleLayer },
        Feathers = feathers,
        Shine = shine,
        Sparkles = sparkles,
        SetFeatherConfig = setFeatherConfig,
        PreviewDraft = previewDraft,
        Replay = replay,
        ScrubBurst = scrubBurst,
        ExportConfig = exportConfig
    }
end
