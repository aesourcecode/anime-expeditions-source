local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local BingoEventInfo = require(ReplicatedStorage.Shared.Information.Events.BingoEvent)

local BoardSize = BingoEventInfo.BoardSize

local FilledSymbol = "X"
local EmptySymbol = " "

local function GetPlayerData(playerClass: PlayerClasses.Class): {
    EventData: { [string]: BingoEventInfo.EventData }?
}
    return {
        EventData = playerClass:Get({ "EventData" })
    }
end

local function GetLineStatus(isComplete: boolean, isClaimed: boolean): string
    if isClaimed then
        return "claimed"
    end
    if isComplete then
        return "complete (unclaimed)"
    end
    return "incomplete"
end

local function BuildBoardLines(targetPlayer: Player, playerClass: PlayerClasses.Class): { string }
    local playerData = GetPlayerData(playerClass)
    local eventData = BingoEventInfo:GetEventData(playerData) or {}
    local filledSpots = eventData.FilledSpots
    local claimedRows = eventData.ClaimedRows
    local claimedColumns = eventData.ClaimedColumns

    local filledCount = BingoEventInfo:GetProgress(playerData)
    local spotCount = BingoEventInfo:GetMaxProgress(playerData)
    local lines = {
        `--- Bingo board for {targetPlayer.Name} ({targetPlayer.UserId}) ---`,
        `BoardId: {eventData.BoardId or 1} | Filled: {filledCount}/{spotCount} | BoardsCompleted: {eventData.BoardsCompleted or 0}`,
        "",
        "Spots: [X] = filled, [ ] = empty",
        ""
    }

    table.insert(lines, "        " .. table.concat(
        (function()
            local columnHeaders = {}
            for columnIndex = 1, BoardSize do
                table.insert(columnHeaders, `C{columnIndex}`)
            end
            return columnHeaders
        end)(),
        "   "
    ))

    for rowIndex = 1, BoardSize do
        local rowCells = {}
        for columnIndex = 1, BoardSize do
            local spotIndex = (rowIndex - 1) * BoardSize + columnIndex
            local symbol = BingoEventInfo:IsSpotFilled(filledSpots, spotIndex) and FilledSymbol or EmptySymbol
            table.insert(rowCells, `[{symbol}]`)
        end

        local rowLineStatus = GetLineStatus(
            BingoEventInfo:IsRowComplete(filledSpots, rowIndex),
            BingoEventInfo:IsLineClaimed(claimedRows, rowIndex)
        )

        table.insert(lines, `R{rowIndex}   {table.concat(rowCells, " ")}   row: {rowLineStatus}`)
    end

    table.insert(lines, "")
    table.insert(lines, "Column line rewards:")

    for columnIndex = 1, BoardSize do
        local columnLineStatus = GetLineStatus(
            BingoEventInfo:IsColumnComplete(filledSpots, columnIndex),
            BingoEventInfo:IsLineClaimed(claimedColumns, columnIndex)
        )
        table.insert(lines, `  Col {columnIndex}: {columnLineStatus}`)
    end

    table.insert(lines, "---")
    return lines
end

return function(context, player: Player?)
    local targetPlayer = player or context.Executor
    local playerClass = PlayerClasses[targetPlayer]
    if not playerClass then
        return `No PlayerClass for {targetPlayer.Name}`
    end

    local lines = BuildBoardLines(targetPlayer, playerClass)
    print(lines)
    return table.concat(lines, "\n")
end
