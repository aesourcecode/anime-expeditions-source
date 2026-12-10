local Package = script:FindFirstAncestor("FusionPackage")

local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local Reducer = require(script.Parent.Reducer)
local State = require(Package.State)
local UI = require(Package.Components.Menu.DesignedMenus.UI)
local Children = Fusion.Children
local peek = Fusion.peek

return function(name)
    return function(target: Instance, parentScope: Fusion.Scope?)
        local scope = if parentScope
            then Fusion.innerScope(parentScope, Fusion, State)
            else Fusion.scoped(Fusion, State)
        local scope = UI.Scope(scope)
        local scenario = scope:Value("Default")
        local data = scope:Value(Fixtures.Create(name, "Default"))
        local visible = scope:Value(true)
        local busy = scope:Value(false)
        local viewportSize = scope:Value(Vector2.new(1920, 1080))
        local previewScale = scope:Computed(function(use)
            local size = use(viewportSize)

            return math.max(0.001, math.min(size.X / 1920, size.Y / 1080))
        end)
        local status = scope:Value("Interactive story • sample progress and balances")
        local constructor = require(Package.Components.Menu.DesignedMenus[name])
        scope:Observer(scenario):onChange(function()
            data:set(Fixtures.Create(name, peek(scenario)))
            visible:set(true)
            busy:set(false)
            status:set("Scenario: " .. peek(scenario))
        end)
        local root = scope:New "Frame" {
            Name = name .. "Story",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(12, 12, 14),
            BackgroundTransparency = if name == "HeadlinerHunt" or name == "BossIntel" then 1 else 0,
            BorderSizePixel = 0,
            Parent = target,

            [Children] = {
                UI.Frame(scope, "PreviewCanvas", 0, 68, 0, 0, {
                    constructor(scope, {
                        Data = data,
                        Visible = visible,
                        Busy = busy,
                        DeviceScale = previewScale,
                        OnClose = function()
                            visible:set(false)
                            status:set("Menu closed. Reset to reopen.")
                        end,
                        OnAction = function(action, payload)
                            local nextData, message = Reducer.Apply(name, peek(data), action, payload)
                            data:set(nextData)
                            status:set(message)
                        end
                    })
                }, {
                    Size = UDim2.new(1, 0, 1, -112),
                    [Fusion.Out("AbsoluteSize")] = viewportSize
                }),
                UI.Frame(scope, "StoryControls", 12, 8, 908, 44, {
                    UI.Tabs(
                        scope,
                        { "Default", "Empty", "Ready", "Long Content" },
                        scenario,
                        0,
                        0,
                        604,
                        UI.Theme.Gradients.Blue
                    ),
                    UI.Button(scope, "Reset", 616, 0, 124, UI.Theme.Gradients.Grey, function()
                        data:set(Fixtures.Create(name, peek(scenario)))
                        visible:set(true)
                        busy:set(false)
                        status:set("Story reset")
                    end, { Height = 44 }),
                    UI.Button(scope, "Pending", 752, 0, 148, UI.Theme.Gradients.Grey, function()
                        busy:set(not peek(busy))
                        status:set(if peek(busy)
                            then "Simulated request pending. Action controls are disabled."
                            else "Ready")
                    end, { Height = 44, Selected = busy })
                }, { ZIndex = 2000 }),
                UI.Frame(scope, "StoryStatus", 0, 0, 1000, 32, {
                    UI.Text(scope, status, 12, 0, 976, 32, "Meta", { Color = UI.Theme.Muted })
                }, { Position = UDim2.new(0, 0, 1, -32), ZIndex = 2000 })
            }
        }
        return function()
            scope:doCleanup()
        end
    end
end
