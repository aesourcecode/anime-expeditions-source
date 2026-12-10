local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = Block.Properties & {
    UnitStates: UnitProcessor.State,
    TextSize: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 8),
    TextSize = 18
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local unitStates: UnitProcessor.State = props.UnitStates
    local hasLevel = scope:IsValid(unitStates.Level)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasLevel) then
            local maxLevel = scope:KeyOf(Dependencies.Information.UnitLevelInfo, "MaxLevel")
            local isMaxed = scope:Computed(function(use, scope: typeof(scope))
                local level = use(unitStates.Level) or 0
                local maxLevel = use(maxLevel) or 30
                return level >= maxLevel
            end)
            local progress = scope:Computed(function(use, scope: typeof(scope))
                local isMaxed = use(isMaxed)
                if not isMaxed then
                    local exp = use(unitStates.Exp) or 0
                    local maxExp = use(unitStates.MaxExp) or 1
                    return exp / math.max(1, maxExp)
                end
                return 1
            end)

            return scope:MultiLabeledBar(Utils.merge(props, {
                Progress = progress,
                Gradient = Colors.Gradients.BrightYellow,
                BackgroundColor = props.BackgroundColor,
                UseSpring = false,

                Labels = {
                    [1] = {
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local level = use(unitStates.Level)
                            return `Lvl {level}`
                        end),
                        TextSize = props.TextSize,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    },
                    [2] = {
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local exp = use(unitStates.Exp) or 0
                            local isMaxed = use(isMaxed)
                            if not isMaxed then
                                local maxExp = use(unitStates.MaxExp) or 1
                                local expLeft = maxExp - exp
                                return `{Utils.convertNumber(expLeft)} XP Left`
                            end
                        end),
                        TextSize = props.TextSize - 2,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }
                }
            }))
        end
    end)
end

--[[

                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local exp = use(unitStates.Exp) or 0
                                    local isMaxed = use(isMaxed)
                                    if not isMaxed then
                                        local maxExp = use(unitStates.MaxExp) or 1
                                        local expLeft = maxExp - exp
                                        return `{Utils.convertNumber(expLeft)} XP Left`
                                    end
                                end),
]]
