local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope, inputName: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State)

    local preferredInput = scope:PreferredInput()
    local bindingName = scope:Switch(preferredInput)(Dependencies.Information.Keybinds.PreferredInputMapping)
    local displayName = scope:Switch(inputName)(Constants.KeybindDisplayNames, inputName)

    local inputAction = scope:KeyOf(Dependencies.InputActions, inputName, "InputAction")
    local inputBinding = scope:KeyOf(Dependencies.InputActions, inputName, bindingName)
    local hasInputBinding = scope:IsValid(inputBinding)
    local isClearable = scope:HasTag(inputAction, "ClearAllowed")

    local keyCode = scope:PropertyOf(inputBinding, "KeyCode")
    local keyName = scope:KeyOf(keyCode, "Name")
    local isBound = scope:IsNotEqual(keyCode, Enum.KeyCode.Unknown)

    local keyIcon = scope:Switch(keyName)(Images.InputIcons)
    local displayedIcon = scope:Computed(function(use, scope: typeof(scope))
        if not use(isBound) then
            return
        end
        if not use(hasInputBinding) then
            return Images.InputIcons.MouseLeftButton
        end
        return use(keyIcon)
    end)
    local preferredIcon = scope:Switch(preferredInput)({
        Default = displayedIcon,
        [Enum.PreferredInput.Touch] = Images.InputIcons.Touch
    })

    return {
        Input = inputName,
        PreferredInput = preferredInput,
        InputBinding = inputBinding,
        DisplayName = displayName,
        ShortName = scope:Switch(inputName)(Constants.KeybindShortNames, displayName),
        HasBinding = scope:And(isBound, scope:IsValid(keyName, "string")),
        IsClearable = isClearable,

        Icon = preferredIcon,
        HasIcon = scope:IsValid(preferredIcon),

        KeyCode = keyCode,
        KeyName = keyName,
        KeyDisplayName = scope:Switch(keyName)(Constants.InputDisplayNames, keyName),
        KeyShortName = scope:Switch(keyName)(Constants.InputShortNames, keyName)
    }
end

export type State = typeof(processor())
return processor
