local BaseBattlepassClass = require(script.Parent.Base)

local Battlepass = {}
Battlepass.__index = Battlepass

type Battlepass = typeof(setmetatable({} :: {}, Battlepass))
export type Class = Battlepass & BaseBattlepassClass.Class

function Battlepass.new(props: BaseBattlepassClass.Properties): Class
    local self = setmetatable(BaseBattlepassClass.new(props) :: any, Battlepass) :: Class
    setmetatable(Battlepass, BaseBattlepassClass)

    return self
end

function Battlepass.GetQuestExp(self: Class, category: string, questName: string): number
    if category ~= "VillainInvasion" then
        return
    end

    if questName == "CompleteAll" then
        return 4000
    end

    return 1000
end

return Battlepass
