local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(data: { [string]: {} })
    local output = {}

    for index, sheetInfo in data do
        local portalName = sheetInfo["Internal Name"]
        if not portalName then
            continue
        end

        local portalInfo = {
            PossibleMaps = Information:ParseSheetKey(sheetInfo, "Possible Maps", "array"),

            ModifierCount = Information:ParseSheetKey(sheetInfo, "Modifier Count", "number"),
            ElementCount = Information:ParseSheetKey(sheetInfo, "Element Count", "number"),
            ArchetypeCount = Information:ParseSheetKey(sheetInfo, "Archetype Count", "number"),

            PossibleModifiers = Information:ParseSheetKey(sheetInfo, "Possible Modifiers", "array"),
            PossibleElements = Information:ParseSheetKey(sheetInfo, "Possible Elements", "array"),
            PossibleArchetypes = Information:ParseSheetKey(sheetInfo, "Possible Archetypes", "array"),

            ForcedModifiers = Information:ParseSheetKey(sheetInfo, "Forced Modifiers", "array"),
            ForcedElements = Information:ParseSheetKey(sheetInfo, "Forced Elements", "array"),
            ForcedArchetypes = Information:ParseSheetKey(sheetInfo, "Forced Archetypes", "array"),

            PossibleElementValues = {},
            PossibleArchetypeValues = {}
        }
        output[portalName] = portalInfo

        for index = 1, portalInfo.ElementCount do
            portalInfo.PossibleElementValues[index] =
                Information:ParseSheetKey(sheetInfo, `Element {index} Value`, "range")
        end
        for index = 1, portalInfo.ArchetypeCount do
            portalInfo.PossibleArchetypeValues[index] =
                Information:ParseSheetKey(sheetInfo, `Archetype {index} Value`, "range")
        end
    end
    return output
end
