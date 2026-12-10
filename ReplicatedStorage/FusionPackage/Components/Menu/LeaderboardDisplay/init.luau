local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local currentCamera = workspace.CurrentCamera

local Components = {}
export type Properties = {
    Adornee: Fusion.UsedAs<Instance>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isVisible = scope:Value(false)
    local maxDistance = scope:AttributeOf(props.Adornee, "MaxDistance")
    local adorneeCFrame = scope:PropertyOf(props.Adornee, "CFrame")
    local cameraCFrame = scope:PropertyOf(currentCamera, "CFrame")

    local function updateVisibility()
        local maxDistance = peek(maxDistance) or 75
        local adorneeCFrame = peek(adorneeCFrame) or CFrame.identity
        local cameraCFrame = peek(cameraCFrame) or CFrame.identity
        local magnitude = (adorneeCFrame.Position - cameraCFrame.Position).Magnitude
        isVisible:set(magnitude <= maxDistance)
    end
    scope:Observer(adorneeCFrame):onBind(function()
        Utils.debounceCall(0.5, true, updateVisibility)
    end)
    scope:Observer(cameraCFrame):onChange(function()
        Utils.debounceCall(0.5, true, updateVisibility)
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(isVisible) then
            return
        end

        local screenParent = scope:PropertyOf(props.Adornee, "Parent")
        local screenSize =
            scope:Fallback(scope:AttributeOf(props.Adornee, "ScreenSize"), scope:PropertyOf(props.Adornee, "Size"))
        local screenOffset = scope:AttributeOf(props.Adornee, "ScreenOffset")
        local pixelsPerStud = scope:Fallback(scope:AttributeOf(props.Adornee, "PixelsPerStud"), 40)
        local leaderboardType = scope:AttributeOf(props.Adornee, "LeaderboardType")
        local constructor = scope:ChildOf(script.LeaderboardTypes, leaderboardType)

        local screenPart = scope:New "Part" {
            Size = screenSize,
            CFrame = scope:Computed(function(use)
                local screenOffset = use(screenOffset) or CFrame.identity
                local adorneeCFrame = use(adorneeCFrame) or CFrame.identity
                return adorneeCFrame * screenOffset
            end),
            Transparency = 1,
            Anchored = true,
            CanCollide = false,
            CanTouch = false,
            AudioCanCollide = false,
            Parent = screenParent
        }

        return scope:New "SurfaceGui" {
            Active = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            LightInfluence = 0,
            Brightness = 1.5,
            PixelsPerStud = pixelsPerStud,
            ClipsDescendants = true,
            Adornee = screenPart,

            [Children] = {
                scope:Construct(constructor, Utils.merge(props, { UIScale = 1 }))
            }
        }
    end)
end
