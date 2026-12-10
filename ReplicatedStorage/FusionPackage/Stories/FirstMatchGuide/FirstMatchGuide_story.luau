local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GuideView = require(Package.Components.Game.FirstMatchGuide.View)
}

local SCENARIOS = { "Place", "Danger", "Upgrade", "Final Upgrade", "Missing Target" }
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)

local function createGuide(scenario: string)
    local isUpgrade = scenario == "Upgrade" or scenario == "Final Upgrade"
    return {
        Action = if isUpgrade then "Upgrade" else "Place",
        Reason = if scenario == "Danger" then "ApproachingBase" else "NoPlacement",
        SlotIndex = 1,
        UpgradeStep = if scenario == "Final Upgrade" then 3 else 1,
        UpgradeCount = 3
    }
end

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Fixtures are local to this mount; no player data or gameplay actions are used.
    local scenario = scope:Value("Place")
    local guide = scope:Value(createGuide("Place"))
    local stage = scope:Value("Select")
    local visible = scope:Value(true)
    local smallViewport = scope:Value(false)
    local viewportSize = scope:Value(Vector2.new(1280, 720))
    local rootSize = scope:Value(Vector2.new(1280, 840))
    local status = scope:Value("Preview only · Select the highlighted hotbar button to begin.")
    local previewScale = scope:Computed(function(use)
        local size = use(viewportSize)
        return math.max(0.1, math.min(size.X / 1280, size.Y / 720, 1))
    end)
    local toolbarScale = scope:Computed(function(use)
        return math.max(0.1, math.min(1, (use(rootSize).X - 24) / 916))
    end)
    local missingTarget = scope:Computed(function(use)
        return use(scenario) == "Missing Target"
    end)

    local function reset()
        local name = peek(scenario)
        guide:set(createGuide(name))
        stage:set(if name == "Final Upgrade" then "Upgrade" elseif name == "Upgrade" then "SelectUnit" else "Select")
        visible:set(true)
        status:set(if name == "Missing Target"
            then "Preview only · Target is absent. The guide must remain readable without blocking the canvas."
            else "Preview only · Click the indicated control to advance the isolated lesson.")
    end

    local function complete()
        visible:set(false)
        status:set("Preview complete · The guide has closed. Reset / Reopen starts this scenario again.")
    end

    local hotbarButton = scope:PrimaryButton({
        Name = "PreviewHotbarTarget",
        Size = UDim2.fromOffset(166, 76),
        Position = UDim2.new(0.5, 0, 0.88, 0),
        Text = "Hotbar Slot 1",
        TextSize = 20,
        Gradient = Colors.Gradients.Yellow,
        Visible = scope:Computed(function(use)
            return not use(missingTarget) and use(stage) == "Select"
        end),
        [OnEvent("Activated")] = function()
            if not peek(visible) or peek(stage) ~= "Select" then
                return
            end
            stage:set("Place")
            status:set("Preview only · Hotbar selected. Click Place Unit to simulate a valid placement.")
        end,
        [Children] = scope:New "UIScale" { Scale = previewScale }
    })
    local placeButton = scope:PrimaryButton({
        Name = "PreviewPlacement",
        Size = UDim2.fromOffset(204, 56),
        Position = UDim2.fromScale(0.5, 0.7),
        Text = "Place Unit",
        TextSize = 22,
        Gradient = Colors.Gradients.Green,
        Visible = scope:Computed(function(use)
            return use(stage) == "Place"
        end),
        [OnEvent("Activated")] = function()
            if not peek(visible) or peek(stage) ~= "Place" then
                return
            end
            if peek(scenario) == "Danger" then
                complete()
                return
            end
            local nextGuide = table.clone(peek(guide))
            nextGuide.Action = "Upgrade"
            stage:set("SelectUnit")
            guide:set(nextGuide)
            status:set("Preview only · Unit placed. Select Unit opens the simulated upgrade action.")
        end,
        [Children] = scope:New "UIScale" { Scale = previewScale }
    })
    local unitButton = scope:PrimaryButton({
        Name = "PreviewUnit",
        Size = UDim2.fromOffset(210, 58),
        Position = UDim2.fromScale(0.38, 0.68),
        Text = "Select Unit",
        TextSize = 22,
        Gradient = Colors.Gradients.Blue,
        Visible = scope:Computed(function(use)
            return use(stage) == "SelectUnit"
        end),
        [OnEvent("Activated")] = function()
            if not peek(visible) or peek(stage) ~= "SelectUnit" then
                return
            end
            stage:set("Upgrade")
            status:set(
                "Preview only · Upgrade is the real spotlight target. Each click advances local fixture progress."
            )
        end,
        [Children] = scope:New "UIScale" { Scale = previewScale }
    })
    local upgradeButton = scope:PrimaryButton({
        Name = "PreviewUpgradeTarget",
        Size = UDim2.fromOffset(196, 58),
        Position = UDim2.fromScale(0.8, 0.77),
        Text = "Upgrade",
        TextSize = 24,
        Gradient = Colors.Gradients.Green,
        Visible = scope:Computed(function(use)
            return use(stage) == "Upgrade"
        end),
        [OnEvent("Activated")] = function()
            if not peek(visible) or peek(stage) ~= "Upgrade" then
                return
            end
            local current = peek(guide)
            if current.UpgradeStep >= current.UpgradeCount then
                complete()
                return
            end
            local nextGuide = table.clone(current)
            nextGuide.UpgradeStep += 1
            guide:set(nextGuide)
            status:set(`Preview only · Upgrade {current.UpgradeStep} completed. No Yen was spent.`)
        end,
        [Children] = scope:New "UIScale" { Scale = previewScale }
    })
    local guideTarget = scope:Computed(function(use)
        if use(missingTarget) then
            return nil
        end
        local current = use(stage)
        return if current == "Select" then hotbarButton elseif current == "Upgrade" then upgradeButton else nil
    end)

    local scenarioButtons = {}
    for index, name in SCENARIOS do
        scenarioButtons[index] = scope:PrimaryButton({
            Name = name .. "Scenario",
            Size = UDim2.fromOffset(174, 38),
            Position = UDim2.fromOffset((index - 1) * 184, 0),
            AnchorPoint = Vector2.zero,
            Text = name,
            TextSize = 18,
            Gradient = scope:Computed(function(use)
                return if use(scenario) == name then Colors.Gradients.Blue else Colors.Gradients.DarkGrey
            end),
            [OnEvent("Activated")] = function()
                scenario:set(name)
                reset()
            end
        })
    end

    local root = scope:New "Frame" {
        Name = "FirstMatchGuideStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(16, 18, 22),
        BorderSizePixel = 0,
        Parent = target,
        [Fusion.Out("AbsoluteSize")] = rootSize,
        [Children] = {
            Toolbar = scope:New "Frame" {
                Name = "StoryControls",
                Size = UDim2.fromOffset(916, 88),
                Position = UDim2.new(0.5, 0, 0, 10),
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundTransparency = 1,
                ZIndex = 2000,
                [Children] = {
                    scenarioButtons,
                    scope:New "UIScale" { Scale = toolbarScale },
                    scope:PrimaryButton({
                        Name = "ResetPreview",
                        Size = UDim2.fromOffset(224, 36),
                        Position = UDim2.fromOffset(0, 50),
                        AnchorPoint = Vector2.zero,
                        Text = "Reset / Reopen",
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,
                        [OnEvent("Activated")] = reset
                    }),
                    scope:PrimaryButton({
                        Name = "TogglePreview",
                        Size = UDim2.fromOffset(182, 36),
                        Position = UDim2.fromOffset(236, 50),
                        AnchorPoint = Vector2.zero,
                        Text = scope:Computed(function(use)
                            return if use(visible) then "Hide Guide" else "Reopen Guide"
                        end),
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,
                        [OnEvent("Activated")] = function()
                            visible:set(not peek(visible))
                            status:set(
                                if peek(visible)
                                    then "Preview only · Guide reopened at the current step."
                                    else "Preview only · Guide hidden and its presentation scope cleaned up."
                            )
                        end
                    }),
                    scope:PrimaryButton({
                        Name = "ToggleSmallViewport",
                        Size = UDim2.fromOffset(232, 36),
                        Position = UDim2.fromOffset(430, 50),
                        AnchorPoint = Vector2.zero,
                        Text = scope:Computed(function(use)
                            return if use(smallViewport) then "Normal Viewport" else "Small Viewport"
                        end),
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,
                        [OnEvent("Activated")] = function()
                            smallViewport:set(not peek(smallViewport))
                        end
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(238, 36),
                        Position = UDim2.fromOffset(674, 50),
                        Text = "Isolated UI Preview",
                        TextSize = 16,
                        FontFace = BODY_FONT,
                        TextColor3 = Color3.fromRGB(185, 195, 211)
                    })
                }
            },
            PreviewRegion = scope:New "Frame" {
                Name = "PreviewRegion",
                Size = UDim2.new(1, -24, 1, -160),
                Position = UDim2.fromOffset(12, 110),
                BackgroundTransparency = 1,
                [Children] = scope:New "Frame" {
                    Name = "PreviewCanvas",
                    Size = scope:Computed(function(use)
                        return if use(smallViewport) then UDim2.fromScale(0.7, 0.7) else UDim2.fromScale(1, 1)
                    end),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Color3.fromRGB(32, 41, 42),
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                    [Fusion.Out("AbsoluteSize")] = viewportSize,
                    [Children] = {
                        hotbarButton,
                        placeButton,
                        unitButton,
                        upgradeButton,
                        scope:New "UIGradient" {
                            Color = ColorSequence.new(Color3.fromRGB(192, 205, 217), Color3.fromRGB(94, 130, 115)),
                            Rotation = 90
                        },
                        scope:StyledTextLabel({
                            Name = "FixtureLabel",
                            Size = UDim2.new(1, -32, 0, 24),
                            Position = UDim2.fromOffset(16, 12),
                            Text = "Preview controls simulate the hotbar, placement and upgrade targets.",
                            TextSize = 14,
                            FontFace = BODY_FONT,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextColor3 = Color3.fromRGB(192, 200, 207)
                        }),
                        Guide = scope:Computed(function(use, scope: typeof(scope))
                            if not use(visible) then
                                return nil
                            end
                            local view = scope:GuideView({
                                Guide = use(guide),
                                Stage = stage,
                                Target = guideTarget,
                                Scale = previewScale
                            })
                            view.ZIndex = 50
                            return view
                        end)
                    }
                }
            },
            Status = scope:StyledTextLabel({
                Name = "PreviewStatus",
                Size = UDim2.new(1, -24, 0, 42),
                Position = UDim2.new(0, 12, 1, -46),
                Text = status,
                TextSize = 14,
                TextWrapped = true,
                FontFace = BODY_FONT,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = Color3.fromRGB(196, 204, 215),
                ZIndex = 2000
            })
        }
    }

    scope:Observer(stage):onBind(function()
        root:SetAttribute("PreviewStage", peek(stage))
    end)
    scope:Observer(scenario):onBind(function()
        root:SetAttribute("PreviewScenario", peek(scenario))
    end)

    return function()
        scope:doCleanup()
    end
end
