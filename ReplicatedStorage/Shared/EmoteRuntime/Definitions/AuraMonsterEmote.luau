-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Load paired tracks with LoadOnly = true, then
-- context:PlayTogether { actorTrack, propTrack }. Keep player/workspace access in the
-- context. Copy Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local SCREEN_OFFSET = CFrame.new(-5, 2, 0) * CFrame.Angles(0, math.rad(-90), 0)
local RIG_OFFSET = CFrame.new(0, 0, 5) * CFrame.Angles(math.rad(-11.351), math.rad(29.619), math.rad(5.038))
local Emote: Types.Definition = {
    Information = { Grounded = true, MovementCancel = true, IgnoreFollowers = true },
    Play = function(context: Types.Context)
        local portrait = context:CloneCharacter(context.Character)
        portrait:ScaleTo(1)
        local portraitRoot = portrait.PrimaryPart
        assert(portraitRoot)
        portrait:PivotTo(RIG_OFFSET * portraitRoot.PivotOffset)
        portraitRoot.Anchored = true

        context:Freeze()
        context:SetCFrame(context.Root.CFrame * context:Offset(CFrame.new(0, 1, 0)))
        local stage = context:Attach(context:Clone(context:Model("Meshes/Asset")), context.Root)
        local screen = Instance.new("Part")
        screen.Name = "EmotePortraitScreen"
        screen:SetAttribute("EmotePresentation", true)
        screen.Transparency = 1
        screen.Size = Vector3.new(25, 15, 0.1) * context.Character:GetScale()
        screen.CanCollide = false
        screen.CanTouch = false
        screen.CanQuery = false
        screen.Massless = true
        context:Weld(context.Root, screen, SCREEN_OFFSET)
        screen.Parent = context.Character
        context:Add(screen)

        local surface = Instance.new("SurfaceGui")
        surface.Name = "EmotePortraitSurface"
        surface.Adornee = screen
        surface.Face = Enum.NormalId.Front
        surface.LightInfluence = 0
        surface.CanvasSize = Vector2.new(750, 450)
        surface.Parent = context:GuiParent()
        context:Add(surface)
        local viewport = Instance.new("ViewportFrame")
        viewport.Size = UDim2.fromScale(1, 1)
        viewport.BackgroundTransparency = 1
        viewport.Ambient = Color3.fromRGB(200, 200, 200)
        viewport.Parent = surface
        context:Clone(context:Asset("Meshes/UIGradient")).Parent = viewport
        local world = Instance.new("WorldModel")
        world.Parent = viewport
        portrait.Parent = world
        local camera = Instance.new("Camera")
        camera.CFrame = CFrame.lookAt(Vector3.new(0, 1, 0), portraitRoot.Position)
        camera.Parent = viewport
        viewport.CurrentCamera = camera

        local portraitTrack = context:PlayAnimation(portrait, context:Animation("Animations/Background"), {
            Looped = true,
            LoadOnly = true
        })
        local actorTrack = context:PlayAnimation(context.Character, context:Animation("Animations/Walk"), {
            Looped = true,
            LoadOnly = true
        })
        local stairs = stage:FindFirstChild("Stairs")
        assert(stairs and stairs:IsA("Model"))
        local track =
            context:PlayAnimation(stairs, context:Animation("Animations/Stairs"), { Looped = true, LoadOnly = true })
        local effects = stage:FindFirstChild("StepVFX")
        if effects then
            context:Connect(track:GetMarkerReachedSignal("Step"), function()
                context:Emit(effects)
            end)
        end
        context:PlayTogether({ actorTrack, portraitTrack, track })
        context:PlaySound(context:Sound("Sounds/Sound"), true)
    end
}
return Emote
