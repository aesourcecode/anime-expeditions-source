local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    FriendMarkers = require(Package.Components.HUD.FriendMarkers)
}

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else scoped(Fusion, State, Components)

    -- Fixture states; no player data or production friendship changes.
    local cameraFrame = workspace.CurrentCamera.CFrame
    local scenario = scope:Value(1)
    local enabled = scope:Value(true)
    local isFriend = scope:Value(true)
    local scenarios = {
        {
            Name = "Screen edges",
            Points = {
                Vector3.new(-150, 0, -20),
                Vector3.new(150, 0, -20),
                Vector3.new(0, 100, -20),
                Vector3.new(0, -100, -20)
            }
        },
        {
            Name = "Behind camera",
            Points = { Vector3.new(-40, 0, 70), Vector3.new(40, 0, 70), Vector3.new(0, 0, 80) }
        },
        {
            Name = "Same direction",
            Points = {
                Vector3.new(150, 0, -20),
                Vector3.new(150, 1, -20),
                Vector3.new(150, 2, -20)
            }
        },
        { Name = "On screen: hidden", Points = { Vector3.new(0, 0, -100) } },
        { Name = "Respawning: hidden", Points = {} }
    }
    local targets = scope:Computed(function(use, scope: typeof(scope))
        local selected = scenarios[use(scenario)]
        local output = {}

        for index, point in selected.Points do
            output[index] = {
                UserId = if index % 2 == 0 then 156 else 1,
                DisplayName = `Preview friend {index}`,
                IsFriend = isFriend,
                WorldPosition = cameraFrame:PointToWorldSpace(point)
            }
        end
        return output
    end)

    -- Functions
    local function nextScenario()
        scenario:set(peek(scenario) % #scenarios + 1)
    end

    -- Preview
    scope:New "Frame" {
        Name = "FriendMarkersStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.DarkerGray,
        BackgroundTransparency = 0.15,
        Parent = target,

        [Children] = {
            scope:FriendMarkers({
                Targets = targets,
                Enabled = enabled
            }),
            scope:Block({
                Name = "Controls",
                Size = UDim2.fromOffset(310, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Padding = UDim.new(0, 8),
                ZIndex = 10,

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 26),
                        Text = "Lobby Friend Markers",
                        TextSize = 22,
                        LayoutOrder = 1
                    }),
                    scope:PrimaryButton({
                        Name = "NextScenario",
                        Size = UDim2.new(1, 0, 0, 40),
                        Text = scope:Computed(function(use)
                            return scenarios[use(scenario)].Name
                        end),
                        TextSize = 18,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = nextScenario
                    }),
                    scope:PrimaryButton({
                        Name = "ToggleFriendship",
                        Size = UDim2.new(1, 0, 0, 40),
                        Text = "Toggle Friendship",
                        TextSize = 18,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            isFriend:set(not peek(isFriend))
                        end
                    }),
                    scope:PrimaryButton({
                        Name = "ToggleHUD",
                        Size = UDim2.new(1, 0, 0, 40),
                        Text = "Toggle HUD",
                        TextSize = 18,
                        LayoutOrder = 4,

                        [OnEvent("Activated")] = function()
                            enabled:set(not peek(enabled))
                        end
                    })
                }
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
