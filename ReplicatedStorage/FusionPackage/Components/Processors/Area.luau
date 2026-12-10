local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Area: Fusion.UsedAs<string?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local areaInfo = scope:KeyOf(Dependencies.Information.Areas.List, props.Area)
    local areaType = scope:KeyOf(areaInfo, "Type")
    local typeInfo = scope:KeyOf(Dependencies.Information.Areas.Types, areaType)

    return {
        Area = props.Area,
        Info = areaInfo,
        DisplayName = scope:Fallback(scope:KeyOf(areaInfo, "DisplayName"), props.Area),
        Image = scope:KeyOf(areaInfo, "Image"),
        Description = scope:KeyOf(areaInfo, "Description"),
        Gradient = scope:Fallback(scope:KeyOf(areaInfo, "Gradient"), scope:KeyOf(typeInfo, "Gradient")),
        Type = areaType,
        TypeInfo = typeInfo
    }
end

export type State = typeof(processor())
return processor
