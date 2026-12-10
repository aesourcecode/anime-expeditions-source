--[[

ApplicationProfileStore

Attaches payment attempt logging before exposing the shared server ProfileStore module.
Live logging dispatch requires DataModel attributes "PaymentMessageLogEndpointOrigin"
(HTTPS origin with a trailing slash) and "PaymentMessageLogEndpointSecretName" (the
Secrets Store name for the remaining endpoint path, including credentials, without a
leading slash). Configuration is resolved only on dispatch, so logging failures do not
block profile initialization. Configure the secret's allowed domain in Roblox, never a
token in source. No outbound logging or secret access occurs in Studio or unpublished
places; payment attempts there warn and report the unavailable transport explicitly.

--]]

const PaymentMessageLog = require("./PaymentMessageLog")
const ProfileStore = require("@serverpackages/ProfileStore")
const HttpService = game:GetService("HttpService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const IS_ISOLATED = RunService:IsStudio() or game.GameId == 0 or game.PlaceId == 0

local dispatch: (any) -> ()
if IS_ISOLATED then
    dispatch = function()
        error(
            "Payment logging transport is disabled in Studio and unpublished places. Inject a mock transport for isolated tests."
        )
    end
else
    dispatch = function(payload: any)
        const origin = game:GetAttribute("PaymentMessageLogEndpointOrigin")
        const secretName = game:GetAttribute("PaymentMessageLogEndpointSecretName")
        assert(
            type(origin) == "string" and type(secretName) == "string" and secretName ~= "",
            'Payment logging requires DataModel attributes "PaymentMessageLogEndpointOrigin" and "PaymentMessageLogEndpointSecretName", plus the configured endpoint path secret in Roblox Secrets Store.'
        )
        const send = PaymentMessageLog.createSecretDispatch(HttpService, origin, secretName)
        send(payload)
    end
end

PaymentMessageLog.attach(ProfileStore.OnMessageAttempt, function()
    const players = {}
    for _, player in Players:GetPlayers() do
        table.insert(players, { Name = player.Name, UserId = player.UserId })
    end
    return { JobId = game.JobId, Players = players }
end, dispatch, warn)

return ProfileStore
