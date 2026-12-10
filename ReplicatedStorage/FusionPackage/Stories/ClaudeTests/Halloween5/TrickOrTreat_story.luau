-- 5.0 Trick or Treat notification preview (Claude, 2026-10-28). Treat uses the HUD
-- message toast; Trick uses the in-match warning banner, counting down to the teleport.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    Message = require(Package.Components.HUD.Message),
    GameWarning = require(Package.Components.Game.GameWarning)
}

const PREVIEW_LIFETIME = 600

return {
    fusion = Fusion,
    controls = {
        Result = UILabs.Choose({ "Treat", "Trick" }, 1),
        CandyCorn = UILabs.Slider(25, 1, 100, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local result = use(props.controls.Result)
                local amount = use(props.controls.CandyCorn)

                if result == "Trick" then
                    local now = os.time()
                    return scope:GameWarning({
                        Label = "TRICK!",
                        Text = "The door pulls you in!",
                        SubText = "Teleporting to the Trick Stage",
                        Color = Colors.Purple:Lerp(Colors.Black, 0.1),
                        StartTime = now,
                        EndTime = now + PREVIEW_LIFETIME,
                        UseOsTime = true
                    })
                end
                local messages = scope:Message({
                    Size = UDim2.new(1, 0, 0, 160),
                    Position = UDim2.fromScale(0.5, 0.3),
                    AnchorPoint = Vector2.new(0.5, 0.5)
                })
                task.defer(function()
                    scope:GetSignal("SendMessage"):Fire(`Treat! +{amount} Candy Corn`, {
                        Type = "Success",
                        Lifetime = PREVIEW_LIFETIME
                    })
                end)
                return messages
            end)
        }

        return function()
            scope:doCleanup()
        end
    end
}
