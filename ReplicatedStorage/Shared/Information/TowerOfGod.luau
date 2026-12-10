local Elements = require(script.Parent.Elements)

local TowerOfGod = {}

function TowerOfGod:BuildFloorResistances(floor: number)
    local random = Random.new(677777 .. floor)

    local highDebuff = random:NextInteger(55, 75)
    local lowDebuff = random:NextInteger(35, 40)

    if random:NextInteger(0, 1) == 0 then
        highDebuff = -highDebuff
    end

    local physicalValue, magicalValue
    if random:NextInteger(0, 1) == 0 then
        physicalValue, magicalValue = highDebuff, lowDebuff
    else
        physicalValue, magicalValue = lowDebuff, highDebuff
    end

    local twoElements = Elements:GetRandomUniqueElements(2, nil, { "Neutral", "Farm" }, nil, random)
    local element1Value = random:NextInteger(55, 75)
    local element2Value = -random:NextInteger(75, 125)

    return {
        Physical = physicalValue,
        Magical = magicalValue,
        [twoElements[1]] = element1Value,
        [twoElements[2]] = element2Value
    }
end

return TowerOfGod
