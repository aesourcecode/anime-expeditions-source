local ServerStorage = game:GetService("ServerStorage")

local function CallCheck(playerClass: any, methodName: string): string
    local method = playerClass[methodName]
    if typeof(method) ~= "function" then
        return "missing"
    end

    local ok, result = pcall(method, playerClass)
    if not ok then
        return `error: {result}`
    end
    return tostring(result)
end

return function(_context, player: Player)
    local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return `No PlayerClass for {player.Name}`
    end

    local joinData = player:GetJoinData()
    local teleportData = joinData and joinData.TeleportData
    local isGameJoin = teleportData and teleportData.QueueData
    local isFriendJoining = teleportData and teleportData.JoinedFriend

    local lines = {
        `--- InGame status for {player.Name} ({player.UserId}) ---`,
        `IsInGame: {CallCheck(playerClass, "IsInGame")}`,
        `  CurrentGameId: {playerClass.CurrentGameId}`,
        `IsInGamePlace: {CallCheck(playerClass, "IsInGamePlace")}`,
        `  HasJoinData: {joinData ~= nil}`,
        `  HasTeleportData: {teleportData ~= nil}`,
        `  isGameJoin (QueueData): {isGameJoin ~= nil and isGameJoin ~= false}`,
        `  QueueData: {teleportData and teleportData.QueueData}`,
        `  isFriendJoining (JoinedFriend): {isFriendJoining ~= nil and isFriendJoining ~= false}`,
        `  JoinedFriend: {teleportData and teleportData.JoinedFriend}`,
        `IsInAFKChamber: {CallCheck(playerClass, "IsInAFKChamber")}`,
        `IsCutscenePlaying: {CallCheck(playerClass, "IsCutscenePlaying")}`,
        `IsUnitManagementAllowed: {CallCheck(playerClass, "IsUnitManagementAllowed")}`,
        `HasCharacter: {player.Character ~= nil}`,
        `PlaceId: {game.PlaceId}`,
        `JobId: {game.JobId}`
    }

    local currentGame = playerClass:GetCurrentGame()
    if not currentGame then
        table.insert(lines, "CurrentGame: none")
    else
        table.insert(lines, "CurrentGame:")
        table.insert(lines, `  GameID: {currentGame.GameID}`)
        table.insert(lines, `  AttemptID: {currentGame.AttemptID}`)
        table.insert(lines, `  Gamemode: {currentGame:GetGamemode()}`)
        table.insert(lines, `  IsActive: {currentGame:IsActive()}`)
        table.insert(lines, `  IsPaused: {currentGame:IsPaused()}`)
        table.insert(lines, `  State: {currentGame:GetCurrentGameState()}`)
    end
    table.insert(lines, "---")

    return table.concat(lines, "\n")
end
