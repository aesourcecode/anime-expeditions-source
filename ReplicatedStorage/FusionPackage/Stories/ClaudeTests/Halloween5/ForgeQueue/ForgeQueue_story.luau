-- 5.0 Soul Furnace forge queue (Claude, 2026-11-01): the queue chip beside the Forge
-- button, above the Yen row.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ForgeQueue = require(script.Parent.ForgeQueue),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

-- Recipe ids and asset names from Gamemodes.SoulFurnace.Config (RecipeAssets).
const RECIPES = {
    OpenPath = { Name = "Unlock additional path", Asset = "UnlockPath" },
    DamageBoost = { Name = "DMG boost", Asset = "DMGBoost" },
    RangeBoost = { Name = "RNG boost", Asset = "RNGBoost" },
    SpeedBoost = { Name = "SPA boost", Asset = "SPABoost" }
}
const QUEUES = {
    ["Forging + 2 queued"] = { "DamageBoost", "SpeedBoost" },
    ["Forging only"] = {},
    ["Queue full"] = { "DamageBoost", "RangeBoost", "SpeedBoost", "DamageBoost" }
}

return {
    fusion = Fusion,
    controls = {
        View = UILabs.Choose({ "Forging + 2 queued", "Forging only", "Queue full" }, 1),
        SecondsLeft = UILabs.Slider(9, 0, 15, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        -- Fixture furnace in the Processor's shape; cancelling only prints.
        local furnace = {
            Recipes = scope:Value(RECIPES),
            ForgeQueueSize = scope:Value(5),
            Forge = scope:Computed(function(use)
                return {
                    Id = 1,
                    RecipeId = "OpenPath",
                    SecondsLeft = use(props.controls.SecondsLeft),
                    StartedAt = 0,
                    ReadyAt = 15
                }
            end),
            ForgeQueue = scope:Computed(function(use)
                local output = {}
                for index, recipeId in QUEUES[use(props.controls.View)] or {} do
                    table.insert(output, { Id = index + 1, RecipeId = recipeId })
                end
                return output
            end),
            CancelForge = function(jobId: number)
                print(`[ForgeQueue story] cancel job {jobId}`)
            end
        }

        -- Same arrangement as SoulFurnace.BottomHUD: the queue sits outside the layout to
        -- the button's right.
        scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Parent = props.target,

            [Children] = {
                scope:New "UIScale" {
                    Scale = scope:DeviceScale()
                },
                scope:Block({
                    Size = UDim2.fromOffset(200, 48),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = {
                        scope:PrimaryButton({
                            Size = UDim2.fromScale(1, 1),
                            Text = "Forge",
                            TextSize = 22,
                            Icon = Images.Icons_26px.Flame,
                            Gradient = Colors.Gradients.FireGradient
                        }),
                        scope:Sizeless({
                            [Children] = scope:Block({
                                Position = UDim2.new(1, 16, 0.5, 0),
                                AnchorPoint = Vector2.new(0, 0.5),

                                [Children] = scope:ForgeQueue({
                                    Furnace = furnace
                                })
                            })
                        })
                    }
                })
            }
        })
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
