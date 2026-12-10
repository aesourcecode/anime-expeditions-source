local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    ExpeditionReadiness = require(Package.Components.Menu.ExpeditionReadiness),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated fixture state
    local scenario = scope:Value("Normal")
    local data = scope:Value(Fixtures.Create("Normal"))
    local visible = scope:Value(true)
    local busy = scope:Value(false)
    local requests = scope:Value({})
    local status = scope:Value("Fixture state • No Continue requests recorded")
    local rootSize = scope:Value(Vector2.new(1280, 720))
    local canvasSize = scope:Value(Vector2.new(1280, 530))
    local toolbarScale = scope:Computed(function(use)
        return math.max(0.01, math.min(1, (use(rootSize).X - 24) / 900))
    end)
    local toolbarHeight = scope:Computed(function(use)
        return 122 * use(toolbarScale) + 16
    end)
    local previewScale = scope:Computed(function(use)
        local size = use(canvasSize)
        return math.max(0.01, math.min(1, (size.X - 180) / 680, (size.Y - 120) / 560))
    end)
    local noObjectives = scope:Computed(function(use)
        return #use(data).Objectives == 0
    end)

    local function reset(nextScenario: string)
        scenario:set(nextScenario)
        data:set(Fixtures.Create(nextScenario))
        visible:set(true)
        busy:set(false)
        requests:set({})
        status:set(`Fixture state • {nextScenario} • No Continue requests recorded`)
    end

    local function changeProgress(id: string, delta: number)
        data:set(Fixtures.ChangeProgress(peek(data), id, delta))
        busy:set(false)
        status:set(`Fixture progress changed • {#peek(requests)} Continue requests recorded`)
    end

    local function fixtureButton(text, x, y, width, activated, disabled, selected)
        return scope:PrimaryButton({
            Name = text,
            Size = UDim2.fromOffset(width, 34),
            Position = UDim2.fromOffset(x, y),
            AnchorPoint = Vector2.zero,
            Text = text,
            TextSize = 17,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
            Gradient = if selected
                then scope:Computed(function(use)
                    return if use(selected) then Colors.Gradients.BrightBlue else Colors.Gradients.Grey
                end)
                else Colors.Gradients.Grey,
            Disabled = disabled,
            [OnEvent("Activated")] = activated
        })
    end

    local scenarioButtons = {}
    for index, name in { "Normal", "Complete", "Empty", "Long Title" } do
        table.insert(
            scenarioButtons,
            fixtureButton(
                name,
                (index - 1) * 154,
                32,
                144,
                function()
                    reset(name)
                end,
                nil,
                scope:Computed(function(use)
                    return use(scenario) == name
                end)
            )
        )
    end

    scope:New "Frame" {
        Name = "ExpeditionReadinessFixtureStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.LightBlack,
        BorderSizePixel = 0,
        Parent = target,
        [Fusion.Out("AbsoluteSize")] = rootSize,

        [Children] = {
            PreviewCanvas = scope:New "Frame" {
                Name = "PreviewCanvas",
                Size = scope:Computed(function(use)
                    return UDim2.new(1, 0, 1, -use(toolbarHeight) - 56)
                end),
                Position = scope:Computed(function(use)
                    return UDim2.fromOffset(0, use(toolbarHeight))
                end),
                BackgroundTransparency = 1,
                [Fusion.Out("AbsoluteSize")] = canvasSize,

                [Children] = {
                    scope:ExpeditionReadiness({
                        Data = data,
                        Visible = visible,
                        Busy = busy,
                        DeviceScale = previewScale,
                        OnClose = function()
                            visible:set(false)
                            status:set("Fixture panel closed • Reset or choose a scenario to reopen")
                        end,
                        OnContinue = function(request)
                            local nextRequests = table.clone(peek(requests))
                            table.insert(nextRequests, request)
                            requests:set(nextRequests)
                            busy:set(true)
                            status:set(
                                `Fixture only • Continue request #{#nextRequests} recorded for {request.RouteTitle}. Reset to clear.`
                            )
                        end
                    })
                }
            },
            StoryControls = scope:New "Frame" {
                Name = "FixtureControls",
                Size = UDim2.fromOffset(900, 122),
                Position = UDim2.fromOffset(12, 8),
                BackgroundTransparency = 1,
                ZIndex = 2000,

                [Children] = {
                    scope:New "UIScale" { Scale = toolbarScale },
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(900, 24),
                        Text = "UI Labs Fixture • Local progress and recorded requests only",
                        TextSize = 18,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    scenarioButtons,
                    fixtureButton("Reset / Reopen", 616, 32, 180, function()
                        reset(peek(scenario))
                    end),
                    fixtureButton("Stages −1", 0, 78, 132, function()
                        changeProgress("stages", -1)
                    end, noObjectives),
                    fixtureButton("Stages +1", 142, 78, 132, function()
                        changeProgress("stages", 1)
                    end, noObjectives),
                    fixtureButton("Enemies −25", 284, 78, 146, function()
                        changeProgress("enemies", -25)
                    end, noObjectives),
                    fixtureButton("Enemies +25", 440, 78, 146, function()
                        changeProgress("enemies", 25)
                    end, noObjectives),
                    fixtureButton("Toggle Unit Limit", 596, 78, 200, function()
                        for _, objective in peek(data).Objectives do
                            if objective.Id == "squad" then
                                changeProgress("squad", if objective.Progress == 0 then 1 else -1)
                                break
                            end
                        end
                    end, noObjectives)
                }
            },
            StoryStatus = scope:New "Frame" {
                Name = "FixtureStatus",
                Size = UDim2.new(1, -24, 0, 48),
                Position = UDim2.new(0, 12, 1, -52),
                BackgroundColor3 = Colors.Black,
                BorderSizePixel = 0,
                ZIndex = 2000,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 10),
                        PaddingRight = UDim.new(0, 10),
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 1),
                        Text = status,
                        TextSize = 16,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left
                    })
                }
            }
        }
    }

    return function()
        scope:doCleanup()
    end
end
