return function(self, cardInfo: {})
    -- grants x anvils
    local gameClass = self.GameClass

    for i = 1, cardInfo.Value do
        if not gameClass or not next(gameClass) or not gameClass:IsActive() then
            break
        end

        local players = gameClass:GetPlayers()
        gameClass:GivePlayersStatAnvil(players)
        task.wait(0.3)
    end
end
