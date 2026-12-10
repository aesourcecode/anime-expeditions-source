local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope, keyword: Fusion.UsedAs<string>?)
    local scope = innerScope(scope, Fusion, State)

    local keyword = keyword or ""
    local keywordInfo = scope:KeyOf(Dependencies.Keywords, "Keywords", keyword)
    local gradient = scope:KeyOf(keywordInfo, "Gradient")
    local infoDescription = scope:KeyOf(keywordInfo, "Description")
    local isAlias = scope:KeyOf(keywordInfo, "Alias")

    local keywordType = scope:KeyOf(keywordInfo, "Type")
    local displayType = scope:Switch(isAlias)({
        Default = keywordType,
        [true] = scope:KeyOf(Dependencies.Keywords, "Keywords", keywordType, "Type")
    })

    local description =
        scope:Fallback(infoDescription, scope:KeyOf(Dependencies.Keywords, "Keywords", keywordType, "Description"))

    return {
        Keyword = keyword,
        Type = displayType,
        DisplayName = scope:Fallback(scope:KeyOf(keywordInfo, "DisplayName"), keyword),
        Description = description,
        HasDescription = scope:IsValid(description),

        Gradient = scope:Fallback(scope:KeyOf(Colors.Gradients, gradient), gradient, Colors.Gradients.White)
    }
end

export type State = typeof(processor())
return processor
