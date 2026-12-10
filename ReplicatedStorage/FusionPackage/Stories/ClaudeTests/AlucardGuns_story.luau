-- GameModes preview (Claude, 2026-10-31): Alucard's gun mode in its AlucardGuns theme and
-- in the Default theme, over a stand-in GameUnitView panel. The top row copies
-- GameUnitView's Styling.Outer row
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    Block = require(Package.Components.Base.Block),
    GameModes = require(Package.Components.Game.GameUnitView.GameModes),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

-- Same as AlucardKit.GunModeOptions (server-only)
local GUN_OPTIONS = {
    {
        Name = "Automatic",
        DisplayName = 'Custom Arms "Piety"',
        Description = 'Switch to Custom Arms "Piety" mode.',
        Image = "rbxassetid://94832528864592",
        Gradient = "Gold"
    },
    {
        Name = "Explosive",
        DisplayName = 'Anti-Freak "Obliteration"',
        Description = 'Switch to Anti-Freak "Obliteration" mode.',
        Image = "rbxassetid://136520863780085",
        Gradient = "KitsuneRed"
    }
}

return {
    fusion = Fusion,
    controls = {
        Theme = UILabs.Choose({ "AlucardGuns", "Default" }, 1),
        Selected = UILabs.Choose({ "Automatic", "Explosive" }, 1),
        IsOwner = true
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)
        local selected = scope:Value(peek(props.controls.Selected))

        scope:Observer(props.controls.Selected):onChange(function()
            selected:set(peek(props.controls.Selected))
        end)
        -- MountUnitView sends this to the server; here the pick is applied straight away
        scope:BindAction("SetUnitMode", function(_modeName: string, optionName: string)
            selected:set(optionName)
        end)

        local gameData = scope:Computed(function(use)
            return {
                Modes = {
                    GunMode = {
                        Selected = use(selected),
                        Subtitle = "Unit Mechanic",
                        Theme = use(props.controls.Theme),
                        Options = GUN_OPTIONS
                    }
                }
            }
        end)

        scope:New "Frame" {
            Size = UDim2.fromOffset(600, 320),
            Position = UDim2.new(0.5, 0, 1, -40),
            AnchorPoint = Vector2.new(0.5, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.2,
            Parent = props.target,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(0, 12)
                },
                scope:New "UIStroke" {
                    Color = Colors.White,
                    Thickness = 2,
                    Transparency = 0.75
                },
                Outer = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.new(0.5, 0, 0, -24),
                    AnchorPoint = Vector2.new(0.5, 1),
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 8),
                    Wraps = true,

                    [Children] = {
                        scope:GameModes({
                            UnitStates = {
                                GameData = gameData,
                                IsOwner = props.controls.IsOwner
                            },
                            LayoutOrder = 20000
                        })
                    }
                })
            }
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
