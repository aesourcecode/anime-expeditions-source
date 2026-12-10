-- 5.0 Soul Furnace preview (Claude, 2026-10-28): heat bar HUD, breakthrough notification
-- and the forge panel.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Utils = require(Package.Utils)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Mock = require(script.Parent.Mock)
local Components = {
    Block = require(Package.Components.Base.Block),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel),
    GameWarning = require(Package.Components.Game.GameWarning),
    HeatBar = require(script.Parent.HeatBar),
    ForgePanel = require(script.Parent.ForgePanel),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

-- Held open for the preview; live, the banner plays for a few seconds
const BANNER_TIME = 600

return {
    fusion = Fusion,
    controls = {
        View = UILabs.Choose({ "HUD", "Breakthrough", "Forge" }, 1),
        Bars = UILabs.Slider(Mock.FurnaceBars, 0, 10, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local view = use(props.controls.View)
                local bars = use(props.controls.Bars)

                if view == "Forge" then
                    scope:ForgePanel({
                        Bars = bars,
                        Souls = Mock.FurnaceSouls,
                        Queue = Mock.ForgeQueue
                    })
                    return nil
                end

                -- A breakthrough fires when a bar fills on 2/4/6/8/10: the in-match
                -- warning banner, recoloured. It plays over the heat bar, so the bar
                -- hides until the banner ends.
                local isBreakthrough = view == "Breakthrough"
                local bannerEnds = os.time() + BANNER_TIME
                local serverTime = scope:ServerTime()
                local bannerPlaying = scope:Computed(function(use)
                    return isBreakthrough and (use(serverTime) or os.time()) < bannerEnds
                end)

                -- Heat bar sits top-centre under the wave/timer row, souls balance
                -- beneath it
                local hud = scope:Block({
                    Size = UDim2.fromOffset(560, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.new(0.5, 0, 0, 88),
                    AnchorPoint = Vector2.new(0.5, 0),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        },
                        scope:HeatBar({
                            Bars = bars,
                            BarSouls = if isBreakthrough then 0 else Mock.FurnaceBarSouls,
                            Hidden = bannerPlaying
                        }),
                        scope:IconLabel({
                            Icon = Images.Icons_26px.Flame,
                            Label = "Souls",
                            Text = Utils.formatNumber(Mock.FurnaceSouls),
                            Gradient = Colors.Gradients.FireGradient,
                            LayoutOrder = 10
                        })
                    }
                })
                if isBreakthrough then
                    local text = Mock.Breakthroughs[bars] or Mock.Breakthroughs[4]
                    return {
                        hud,
                        scope:GameWarning({
                            Label = "BREAKTHROUGH!",
                            Text = text,
                            SubText = `{bars} Heat Bars filled`,
                            Color = Colors.Orange:Lerp(Colors.Black, 0.1),
                            EndTime = bannerEnds,
                            UseOsTime = true
                        })
                    }
                end
                return hud
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
