local BaseBattlepassClass = require(script.Parent.Base)

local Battlepass = {}
Battlepass.__index = Battlepass

type Battlepass = typeof(setmetatable({} :: {}, Battlepass))
export type Class = Battlepass & BaseBattlepassClass.Class

function Battlepass.new(props: BaseBattlepassClass.Properties): Class
    local self = setmetatable(BaseBattlepassClass.new(props) :: any, Battlepass) :: Class
    setmetatable(Battlepass, BaseBattlepassClass)
    self.RewardDisplay = "Fishing Milestone"

    return self
end

function Battlepass.GetQuestExp(self: Class, category: string, questName: string): number
    return 0
end

return Battlepass
