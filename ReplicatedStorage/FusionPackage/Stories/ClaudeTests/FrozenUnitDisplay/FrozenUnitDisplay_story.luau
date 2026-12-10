-- Winter gamemode frozen unit billboards (DEV-163). Bonus data comes from
-- Shared.WinterRules; health values are examples.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local WinterRules = require(ReplicatedStorage.Shared.WinterRules)
local Components = {
    FrozenUnitBillboard = require(Package.Components.Base.Bar.FrozenUnitBillboard)
}

const CAPTIVE_HEALTH = 84_500
const CAPTAIN_ICE_HEALTH = 1_270_000

local pool = WinterRules.Captives.Pool
local poolNames = {}
for _, captive in pool do
    table.insert(poolNames, captive.Name)
end

local function findCaptive(name: string)
    for _, captive in pool do
        if captive.Name == name then
            return captive
        end
    end
    return pool[1]
end

return {
    fusion = Fusion,
    controls = {
        Layout = UILabs.Choose({ "All States", "Single" }, 1),
        Unit = UILabs.Choose(poolNames, 1),
        HealthPercent = UILabs.Slider(100, 0, 100, 1),
        Freed = false,
        Captain = false,
        Wave = UILabs.Slider(12, 1, 20, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        local function billboard(scope: any, captive: any, healthPercent: number, isFreed: boolean, layoutOrder: number)
            return scope:FrozenUnitBillboard({
                Name = captive.Name,
                Health = CAPTIVE_HEALTH * healthPercent / 100,
                MaxHealth = CAPTIVE_HEALTH,
                Bonus = { Stat = captive.Bonus.Stat, Text = captive.Text },
                Freed = isFreed,
                LayoutOrder = layoutOrder
            })
        end

        local function captain(scope: any, healthPercent: number, wave: number, isFreed: boolean, layoutOrder: number)
            return scope:FrozenUnitBillboard({
                Name = WinterRules.Captain.Name,
                Health = CAPTAIN_ICE_HEALTH * healthPercent / 100,
                MaxHealth = CAPTAIN_ICE_HEALTH,
                Captain = true,
                Wave = wave,
                ReleaseWave = WinterRules.Captain.ReleaseWave,
                Freed = isFreed,
                LayoutOrder = layoutOrder
            })
        end

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                if use(props.controls.Layout) == "Single" then
                    local healthPercent = use(props.controls.HealthPercent)
                    local isFreed = use(props.controls.Freed)
                    local content = if use(props.controls.Captain)
                        then captain(scope, healthPercent, use(props.controls.Wave), isFreed, 1)
                        else billboard(scope, findCaptive(use(props.controls.Unit)), healthPercent, isFreed, 1)

                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UIListLayout" {
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center
                            },
                            content
                        }
                    }
                end

                local function boardRow(scope: any, layoutOrder: number, children: { any })
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(0, 0),
                        AutomaticSize = Enum.AutomaticSize.XY,
                        BackgroundTransparency = 1,
                        LayoutOrder = layoutOrder,

                        [Children] = {
                            scope:New "UIListLayout" {
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                Padding = UDim.new(0, 48)
                            },
                            children
                        }
                    }
                end

                return scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIListLayout" {
                            FillDirection = Enum.FillDirection.Vertical,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            SortOrder = Enum.SortOrder.LayoutOrder,
                            Padding = UDim.new(0, 32)
                        },
                        Captives = boardRow(scope, 1, {
                            billboard(scope, pool[1], 100, false, 1),
                            billboard(scope, pool[2], 55, false, 2),
                            billboard(scope, pool[3], 12, false, 3)
                        }),
                        Released = boardRow(scope, 2, {
                            billboard(scope, pool[1], 0, true, 1),
                            captain(scope, 0, 21, true, 2)
                        }),
                        Captain = boardRow(scope, 3, {
                            captain(scope, 100, 12, false, 1),
                            captain(scope, 64, 20, false, 2)
                        })
                    }
                }
            end)
        }

        return function()
            scope:doCleanup()
        end
    end
}
