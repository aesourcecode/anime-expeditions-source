local Fixtures = {}

export type Scenario = "Normal" | "Empty" | "Long Content"

function Fixtures.create(scenario: Scenario)
    if scenario == "Empty" then
        return { Assets = {} }, nil
    end

    if scenario == "Long Content" then
        -- Real catalog names and native multiline passives, without fabricated stats.
        return {
            Assets = { "HellSword", "IchigoEquipment", "MegumiEquipment", "YutaEquipment" }
        },
            "YutaEquipment"
    end

    return {
        Assets = { "Kunai", "Katana", "IchigoEquipment", "YutaEquipment" }
    }, "Kunai"
end

return Fixtures
