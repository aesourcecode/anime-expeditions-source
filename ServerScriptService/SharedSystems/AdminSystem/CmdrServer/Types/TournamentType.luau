local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(registry)
    registry:RegisterType("tournament", {
        Transform = function(text)
            return text
        end,
        Validate = function(text)
            for tournamentId in Information.Tournaments do
                if typeof(tournamentId) == "string" and tournamentId:lower() == text:lower() then
                    return true
                end
            end
            return false, `Tournament "{text}" not found`
        end,
        Autocomplete = function(text)
            local results = {}
            for tournamentId, tournamentInfo in Information.Tournaments do
                if typeof(tournamentInfo) ~= "table" or typeof(tournamentId) ~= "string" then
                    continue
                end
                if text == "" or tournamentId:lower():sub(1, #text) == text:lower() then
                    table.insert(results, tournamentId)
                end
            end
            return results
        end,
        Parse = function(text)
            return text
        end
    })
end
