local ServerStorage = game:GetService("ServerStorage")
local PlayerClass = require(ServerStorage.Modules.PlayerClass)

export type Class = PlayerClass.Class

return {} :: {
    [Player]: Class
}
