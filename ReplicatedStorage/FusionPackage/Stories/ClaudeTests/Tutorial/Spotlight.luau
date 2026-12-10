local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TargetBounds = require(script.Parent.TargetBounds)

export type Properties = {
    Target: Fusion.UsedAs<GuiObject?>,
    Padding: Fusion.UsedAs<number?>,
    CornerRadius: Fusion.UsedAs<number?>,
    DimTransparency: Fusion.UsedAs<number?>,
    ZIndex: Fusion.UsedAs<number?>
}

-- Stroke thickness that reaches past any screen edge from the cutout.
const DIM_REACH = 4000

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local host = scope:Value(nil :: GuiObject?)
    local bounds = TargetBounds(scope, host, props.Target, props.Padding or 8)
    local hasTarget = scope:Computed(function(use)
        return use(bounds).Valid
    end)

    local intro = scope:Intro(16)
    local dimTransparency = scope:Computed(function(use)
        return math.lerp(1, use(props.DimTransparency) or 0.35, use(intro))
    end)
    local cornerRadius = scope:Computed(function(use)
        return UDim.new(0, use(props.CornerRadius) or 12)
    end)

    -- Everything outside the cutout swallows clicks; the cutout itself has nothing in it.
    local function blocker(index: number)
        return scope:New "TextButton" {
            Name = "Blocker" .. index,
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Selectable = false,
            Active = true,
            Visible = hasTarget,
            Position = scope:Computed(function(use)
                local r = use(bounds)
                if index == 2 then
                    return UDim2.fromOffset(0, r.Y + r.H)
                elseif index == 3 then
                    return UDim2.fromOffset(0, r.Y)
                elseif index == 4 then
                    return UDim2.fromOffset(r.X + r.W, r.Y)
                end
                return UDim2.new()
            end),
            Size = scope:Computed(function(use)
                local r = use(bounds)
                if index == 1 then
                    return UDim2.new(1, 0, 0, math.max(r.Y, 0))
                elseif index == 2 then
                    return UDim2.new(1, 0, 1, -(r.Y + r.H))
                elseif index == 3 then
                    return UDim2.fromOffset(math.max(r.X, 0), r.H)
                end
                return UDim2.new(1, -(r.X + r.W), 0, r.H)
            end)
        }
    end

    return host:set(scope:New "Frame" {
        Name = "TutorialSpotlight",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            Cutout = scope:New "Frame" {
                Visible = hasTarget,
                BackgroundTransparency = 1,
                Position = scope:Computed(function(use)
                    local r = use(bounds)
                    return UDim2.fromOffset(r.X, r.Y)
                end),
                Size = scope:Computed(function(use)
                    local r = use(bounds)
                    return UDim2.fromOffset(r.W, r.H)
                end),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = cornerRadius
                    },
                    Dim = scope:New "UIStroke" {
                        Color = Colors.Black,
                        Thickness = DIM_REACH,
                        Transparency = dimTransparency,
                        LineJoinMode = Enum.LineJoinMode.Round
                    },
                    Edge = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = cornerRadius
                            },
                            scope:New "UIStroke" {
                                Color = Colors.White,
                                Thickness = 2,
                                Transparency = scope:Computed(function(use)
                                    return math.lerp(1, 0.4, use(intro))
                                end)
                            }
                        }
                    }
                }
            },
            FullDim = scope:New "TextButton" {
                Text = "",
                AutoButtonColor = false,
                Selectable = false,
                Active = true,
                Visible = scope:Not(hasTarget),
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = dimTransparency
            },
            blocker(1),
            blocker(2),
            blocker(3),
            blocker(4)
        }
    })
end
