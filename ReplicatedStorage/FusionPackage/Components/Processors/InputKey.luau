local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope, inputName: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State)

    local preferredInput = scope:PreferredInput()
    local bindingName = scope:Switch(preferredInput)(Dependencies.Information.Keybinds.PreferredInputMapping)
    local inputBinding = scope:KeyOf(Dependencies.InputActions, inputName, bindingName)
    local keyCode = scope:PropertyOf(inputBinding, "KeyCode")
    local keyName = scope:Fallback(scope:KeyOf(keyCode, "Name"), "Unknown")

    local displayName = scope:Switch(keyName)(Constants.InputDisplayNames, keyName)
    return displayName
end
return processor
