local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek

local Components = {
    UnitPerformance = require(Package.Components.Menu.UnitPerformance),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated preview state
    local rows = scope:Value(Fixtures())
    local open = scope:Value(true)
    local message = scope:Value("Preview data · Row selection is logged here")
    local canvasSize = scope:Value(Vector2.new(1280, 780))
    local scale = scope:Computed(function(use)
        local size = use(canvasSize)
        return math.min(size.X / 1240, size.Y / 780, 1)
    end)

    -- Story actions
    local function setRows(count)
        rows:set(Fixtures(count))
        open:set(true)
    end
    local actions = {
        {
            "Sample",
            function()
                setRows(12)
            end
        },
        {
            "Empty",
            function()
                setRows(0)
            end
        },
        {
            "250 Units",
            function()
                setRows(250)
            end
        },
        {
            "Update",
            function()
                local nextRows = {}
                for id, row in peek(rows) do
                    local copy = table.clone(row)
                    copy.Damage += if copy.IsFarm then 0 else 25000
                    copy.Kills += if copy.IsFarm then 0 else 1
                    copy.Yen += if copy.IsFarm then 1000 else 0
                    nextRows[id] = copy
                end
                rows:set(nextRows)
            end
        },
        {
            "Reopen",
            function()
                open:set(true)
            end
        }
    }
    local controls = {}
    for index, action in actions do
        controls[index] = scope:PrimaryButton({
            Name = action[1],
            Size = UDim2.fromOffset(110, 34),
            Text = action[1],
            TextSize = 16,
            Color = Colors.DeepBlue,
            LayoutOrder = index,

            [OnEvent("Activated")] = action[2]
        })
    end

    scope:Block({
        Name = "UnitPerformanceStory",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        BackgroundColor3 = Colors.Black,
        BackgroundTransparency = 0.1,
        Parent = target,

        [Children] = {
            scope:Block({
                Name = "StoryToolbar",
                Size = UDim2.new(1, 0, 0, 42),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = controls
            }),
            scope:New "Frame" {
                Name = "PreviewCanvas",
                Size = UDim2.fromScale(1, 0),
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                [Out("AbsoluteSize")] = canvasSize,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:Computed(function(use, menuScope: typeof(scope))
                        if not use(open) then
                            return nil
                        end
                        return menuScope:UnitPerformance({
                            Rows = rows,
                            LocalUserID = 1,
                            DeviceScale = scale,
                            OnClose = function()
                                open:set(false)
                            end,
                            OnSelect = function(id)
                                message:set(`Selected placement #{id} · Preview only`)
                            end
                        })
                    end)
                }
            },
            scope:StyledTextLabel({
                Name = "StoryStatus",
                Size = UDim2.new(1, 0, 0, 26),
                Text = message,
                TextSize = 14,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 2
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
