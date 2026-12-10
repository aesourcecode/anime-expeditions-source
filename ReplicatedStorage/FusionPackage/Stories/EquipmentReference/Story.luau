local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    EquipmentReference = require(Package.Components.Menu.EquipmentReference),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(initialScenario: Fixtures.Scenario)
    return function(target: Instance, parentScope: Fusion.Scope?)
        local scope = if parentScope
            then Fusion.innerScope(parentScope, Fusion, State, Components)
            else Fusion.scoped(Fusion, State, Components)

        -- Each mount and reset gets fresh fixture data. No player data is assigned.
        local initialData, initialSelection = Fixtures.create(initialScenario)
        local scenario = scope:Value(initialScenario)
        local data = scope:Value(initialData)
        local selection = scope:Value(initialSelection)
        local visible = scope:Value(true)
        local status = scope:Value("Read-only reference • " .. initialScenario)
        local rootSize = scope:Value(Vector2.new(1280, 720))
        local canvasSize = scope:Value(Vector2.new(1280, 540))
        local toolbarScale = scope:Computed(function(use)
            return math.max(0.01, math.min(1, (use(rootSize).X - 24) / 744))
        end)
        local toolbarHeight = scope:Computed(function(use)
            return 92 * use(toolbarScale) + 16
        end)
        local previewScale = scope:Computed(function(use)
            local size = use(canvasSize)
            return math.max(0.01, math.min(1, (size.X - 160) / 760, (size.Y - 120) / 600))
        end)

        local function reset(nextScenario: Fixtures.Scenario)
            local nextData, nextSelection = Fixtures.create(nextScenario)
            scenario:set(nextScenario)
            data:set(nextData)
            selection:set(nextSelection)
            visible:set(true)
            status:set("Read-only reference • " .. nextScenario)
        end

        local function button(label: string, x: number, width: number, activated: () -> ())
            return scope:PrimaryButton({
                Size = UDim2.fromOffset(width, 40),
                Position = UDim2.fromOffset(x, 40),
                AnchorPoint = Vector2.zero,
                Text = label,
                TextSize = 18,
                Gradient = Colors.Gradients.ItemInventory,
                [OnEvent("Activated")] = activated
            })
        end

        scope:New "Frame" {
            Name = "EquipmentReferenceStory",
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

                    [Children] = scope:EquipmentReference({
                        Data = data,
                        Selection = selection,
                        Visible = visible,
                        DeviceScale = previewScale,
                        OnClose = function()
                            visible:set(false)
                            status:set("Closed • Reopen preserves the selection; Reset restores this scenario.")
                        end,
                        OnSelectionChanged = function(asset)
                            status:set(
                                if asset
                                    then "Selected: " .. asset .. " • Reference only"
                                    else "Empty reference • Choose Normal or Long Content to refill."
                            )
                        end
                    })
                },
                Toolbar = scope:New "Frame" {
                    Name = "StoryControls",
                    Size = UDim2.fromOffset(744, 92),
                    Position = UDim2.fromOffset(12, 8),
                    BackgroundTransparency = 1,
                    ZIndex = 2000,

                    [Children] = {
                        scope:New "UIScale" { Scale = toolbarScale },
                        scope:StyledTextLabel({
                            Size = UDim2.fromOffset(744, 28),
                            Text = "Equipment Reference • Isolated UI Labs",
                            TextSize = 18,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        button("Normal", 0, 124, function()
                            reset("Normal")
                        end),
                        button("Empty", 136, 124, function()
                            reset("Empty")
                        end),
                        button("Long Content", 272, 164, function()
                            reset("Long Content")
                        end),
                        button("Reset", 448, 124, function()
                            reset(peek(scenario))
                        end),
                        button("Reopen", 584, 148, function()
                            visible:set(true)
                            status:set("Reopened • Selection preserved")
                        end)
                    }
                },
                Status = scope:New "Frame" {
                    Name = "StoryStatus",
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
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextWrapped = true
                        })
                    }
                }
            }
        }

        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
end
