local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AllowedClasses = {
    ParticleEmitter = true,
    Beam = true
}

return function(outerScope: Fusion.Scope, toScale: Fusion.UsedAs<Instance>, scale: Fusion.UsedAs<number>)
    local scope

    outerScope:Observer(toScale):onBind(function()
        if scope then
            scope:doCleanup()
            scope = nil
        end

        local toScale = peek(toScale)
        if not toScale then
            return
        end

        scope = innerScope(outerScope, Fusion, State)

        local function addBeam(beam: Beam)
            local initialCurveSize0 = beam.CurveSize0
            local initialCurveSize1 = beam.CurveSize1
            local cleanupObserver = scope:Observer(scale):onBind(function()
                local scale = peek(scale) or 1
                beam.CurveSize0 = initialCurveSize0 * scale
                beam.CurveSize1 = initialCurveSize1 * scale
            end)
            table.insert(scope, beam.Destroying:Once(cleanupObserver))
        end

        local function addDescendant(descendant: Instance)
            if not AllowedClasses[descendant.ClassName] then
                return
            end

            local initialZOffset = descendant.ZOffset
            local cleanupObserver = scope:Observer(scale):onBind(function()
                local scale = peek(scale) or 1
                descendant.ZOffset = initialZOffset * scale
            end)
            table.insert(scope, descendant.Destroying:Once(cleanupObserver))

            -- if descendant:IsA("Beam") then addBeam(descendant) end
        end

        for _, descendant in toScale:GetDescendants() do
            addDescendant(descendant)
        end
        table.insert(scope, toScale.DescendantAdded:Connect(addDescendant))
    end)

    return toScale
end
