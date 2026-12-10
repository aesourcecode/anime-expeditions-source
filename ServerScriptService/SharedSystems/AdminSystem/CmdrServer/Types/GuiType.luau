local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local isClient = RunService:IsClient()

local function getScreenGuiList()
    local output = {}

    if isClient then
        local playerGui = Players.LocalPlayer.PlayerGui

        local function updateList()
            table.clear(output)

            for _, child in playerGui:GetChildren() do
                if child:HasTag("FreecamWhitelist") then
                    continue
                end
                table.insert(output, child.Name)
            end
            table.sort(output)
        end
        playerGui.ChildAdded:Connect(updateList)
        updateList()
    end
    return output
end

return function(registry)
    local Util = registry.Cmdr.Util
    local list = getScreenGuiList()
    local findValue = Util.MakeFuzzyFinder(list)
    local name = "guitype"

    local enumArrayType = {
        Validate = function(text)
            if isClient then
                return findValue(text, true) ~= nil, ("Value %q is not a valid %s."):format(text, name)
            end
            return true
        end,
        Autocomplete = function(text)
            local list = findValue(text)
            return type(list[1]) ~= "string" and Util.GetNames(list) or list
        end,
        Parse = function(text)
            if isClient then
                return findValue(text)
            end
            return string.split(text, ",")
        end,
        Listable = true
    }

    registry:RegisterType("guitypes", enumArrayType)
end
