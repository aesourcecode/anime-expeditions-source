local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local TraitAuras = Assets:WaitForChild("TraitAuras")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}

export type Properties = {
    Trait: Fusion.UsedAs<string>,
    Scale: Fusion.UsedAs<number>,
    WeldTo: Fusion.UsedAs<Model>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local aura = scope:ChildOf(TraitAuras, props.Trait)

    return scope:Computed(function(use, scope: typeof(scope))
        local aura = use(aura)
        if aura then
            local weldTo = use(props.WeldTo)
            local output: Instance = aura:Clone()
            if not output:IsA("Model") then
                output = scope:New "Model" {
                    [Children] = output
                }
            end
            output.Name = "TraitAura"
            table.insert(scope, output)

            local initialScale = output:GetScale()
            scope:Observer(props.Scale):onBind(function()
                local scale = peek(props.Scale) or 1
                output:ScaleTo(initialScale * scale)
            end)

            if weldTo then
                output:PivotTo(weldTo:GetPivot())

                for _, part: BasePart in output:GetChildren() do
                    local unitPart = weldTo:FindFirstChild(part.Name)
                    if not unitPart then
                        continue
                    end
                    local weld = Instance.new("WeldConstraint", part)
                    weld.Part0 = unitPart
                    weld.Part1 = part
                    part.Transparency = 1
                end
            end
            return output
        end
    end)
end
