local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Mode = Package.Components.Gamemodes.IchigoResurrection
local Presentation = require(Mode.Presentation)
local SlotPulse = require(Mode.SlotPulse)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Slot = require(Package.Components.Base.Slot)
}

-- Isolated presentation fixtures only. No game replicas, inventory writes, or network
-- actions.
return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local state = scope:Value(nil)
    local transformed = scope:Value(0)
    local status = scope:Value("Ready · isolated presentation preview")
    local generation = 0
    local attempt = 0
    local thread = nil
    local root
    local frameTime = 0
    local currentPhase = 0
    local phases = { "AwaitingDefeat", "Blackout", "Transforming", "Reveal", "Awakened", "Failed" }

    local function now()
        return if root and root:GetAttribute("Freeze") then frameTime else workspace:GetServerTimeNow()
    end

    local function phase(name, slotIndex)
        frameTime = workspace:GetServerTimeNow()
        if name == "AwaitingDefeat" or name == "Blackout" then
            transformed:set(0)
        elseif name == "Transforming" then
            transformed:set(slotIndex or 3)
        elseif name == "Awakened" or name == "Reveal" then
            transformed:set(6)
        end
        status:set(name .. " · isolated preview; no gameplay or audio")
        local offset = if root:GetAttribute("Freeze") then (if name == "Blackout" then 0.7 else 0.05) else 0
        state:set({
            Phase = name,
            AttemptID = attempt,
            StartedAt = frameTime - offset,
            Duration = if name == "Blackout" then 3 elseif name == "Reveal" then 0.5 else 0.15,
            SlotIndex = if name == "Transforming" then slotIndex or 3 else nil,
            OwnerUserId = 1
        })
    end

    local function stop()
        generation += 1
        if thread then
            pcall(task.cancel, thread)
            thread = nil
        end
    end

    local function replay()
        stop()
        root:SetAttribute("Freeze", false)
        attempt += 1
        local token = generation
        thread = task.spawn(function()
            phase("AwaitingDefeat")
            task.wait(0.5)
            if generation ~= token then
                return
            end
            phase("Blackout")
            task.wait(3)
            for index = 1, 6 do
                if generation ~= token then
                    return
                end
                phase("Transforming", index)
                task.wait(0.15)
            end
            if generation ~= token then
                return
            end
            phase("Reveal")
            task.wait(0.5)
            if generation ~= token then
                return
            end
            phase("Awakened")
            thread = nil
        end)
    end

    root = scope:New "Frame" {
        Name = "MoonbladeResurrectionPreview",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(22, 23, 28),
        BorderSizePixel = 0,
        Parent = target
    }
    local canvas = scope:New "Frame" {
        Name = "Canvas",
        Size = UDim2.new(1, -32, 1, -144),
        Position = UDim2.fromOffset(16, 72),
        BackgroundColor3 = Color3.fromRGB(46, 43, 50),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = root
    } :: Frame
    scope:Block({
        Name = "Controls",
        Size = UDim2.new(1, -32, 0, 48),
        Position = UDim2.fromOffset(16, 12),
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 12),
        Parent = root,
        [Children] = {
            scope:PrimaryButton({
                Size = UDim2.fromOffset(152, 44),
                Text = "Replay",
                TextSize = 22,
                Gradient = Colors.Gradients.Red,
                [OnEvent("Activated")] = replay
            }),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(152, 44),
                Text = "Next Phase",
                TextSize = 22,
                LayoutOrder = 10,
                [OnEvent("Activated")] = function()
                    stop()
                    root:SetAttribute("Freeze", true)
                    currentPhase = currentPhase % #phases + 1
                    phase(phases[currentPhase])
                end
            }),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(120, 44),
                Text = "Reset",
                TextSize = 22,
                LayoutOrder = 20,
                [OnEvent("Activated")] = function()
                    stop()
                    attempt += 1
                    phase("AwaitingDefeat")
                end
            })
        }
    })
    scope:StyledTextLabel({
        Size = UDim2.new(1, -48, 0, 44),
        Position = UDim2.new(0, 24, 1, -56),
        Text = status,
        TextSize = 18,
        TextWrapped = true,
        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
        Parent = root
    })
    scope:StyledTextLabel({
        Size = UDim2.new(1, -48, 0, 80),
        Position = UDim2.fromScale(0.5, 0.35),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Text = "Moonblade Resurrection",
        TextSize = 32,
        Parent = canvas
    })
    local hotbar = scope:Block({
        Name = "PreviewHotbar",
        Size = UDim2.fromOffset(688, 108),
        AutomaticSize = Enum.AutomaticSize.None,
        Position = UDim2.new(0.5, 0, 1, -24),
        AnchorPoint = Vector2.new(0.5, 1),
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 8),
        Parent = canvas
    })
    local scale = scope:New "UIScale" { Parent = hotbar }
    local function resize()
        scale.Scale = math.min(1, math.max(0.35, (canvas.AbsoluteSize.X - 32) / 688))
    end
    table.insert(scope, canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
    resize()
    for index = 1, 6 do
        scope:Slot({
            Size = UDim2.fromOffset(108, 108),
            DisplayType = "Hotbar",
            AssetType = "Unit",
            Asset = scope:Computed(function(use)
                return if use(transformed) >= index then "IchigoVasto" else "IchigoEVO"
            end),
            SlotNumber = index,
            LayoutOrder = index,
            HideIcons = true,
            ShowObtainments = false,
            Parent = hotbar,
            InnerChildren = SlotPulse(scope, { State = state, SlotIndex = index, OwnerUserId = 1, Now = now })
        })
    end
    local overlay = Presentation(scope, { State = state, Now = now, Parent = canvas })
    overlay.ZIndex = 100
    table.insert(
        scope,
        root:GetAttributeChangedSignal("PreviewPhase"):Connect(function()
            stop()
            phase(root:GetAttribute("PreviewPhase") or "AwaitingDefeat")
        end)
    )
    table.insert(scope, stop)
    phase("AwaitingDefeat")
    return function()
        scope:doCleanup()
    end
end
