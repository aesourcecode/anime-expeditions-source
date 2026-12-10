--

return {
    ApplyOps = function(replica, ops)
        for i = 1, #ops do
            local op = ops[i]
            replica:Set(op.path, op.value)
        end
    end,

    SetEnemyHealth = function(replica, ops: {})
        for i = 1, #ops do
            local op = ops[i]
            replica:Set(op.path, op.value)

            if op.damageIndicatorId then
            end
        end
    end
}
