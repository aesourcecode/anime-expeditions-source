return {
    Flight = {
        MovementAccelDivisor = 1.35, -- how quickly the dragon speeds up/slows down toward full speed; bigger = takes longer to reach full speed, smaller = snappier acceleration
        StrafeSpeedMultiplier = 0.7, -- sideways (strafe) speed as a fraction of forward speed; bigger = faster strafing, smaller = slower strafing
        MinHoverHeight = 20, -- lowest height above the ground the dragon is allowed to fly at
        MaxFlightHeight = 150, -- highest height above the ground the dragon is allowed to fly at
        GroundRayDistance = 250, -- how far down the game checks for the ground below the dragon
        EaseZone = 3, -- distance (in studs) near the min/max height where vertical speed eases out instead of stopping abruptly
        CorrectionGain = 4, -- how strongly the dragon gets pushed back when it goes past the min/max height; bigger = snaps back faster, smaller = drifts back slower
        MaxCorrectionSpeedMultiplier = 1.2 -- speed cap (as a multiple of normal flight speed) for that push-back correction
    },

    Turning = {
        AlignResponsiveness = 18, -- how quickly the rider and head turn toward the actual flight direction
        MaxAngularVelocityDegrees = 150, -- limits sudden reversals while the tail catches up
        MaxFlightPitchDegrees = 30,
        MinTurnSpeed = 2 -- retain the last heading when nearly stationary
    },

    Lean = {
        MaxLeanDegrees = 16, -- how far the whole body tilts/banks sideways when turning, like a motorcycle leaning into a curve; bigger = more dramatic lean, smaller = barely leans
        LeanGapDegrees = 55, -- how big of a turn is needed to reach the maximum lean; bigger = needs a sharper turn to lean fully (less sensitive), smaller = leans fully even on small turns (more sensitive)
        LeanResponse = 2.4, -- how quickly the lean angle catches up to its target; bigger = lean changes fast (twitchy), smaller = lean changes slowly (smooth but delayed)
        TorsoMomentumFactor = 0.005, -- how much the player's own torso twists based on sideways flying speed (same system every other mount uses); keep this small, big values make the player's body spin wildly
        TorsoLeanMaxDegrees = 40 -- max angle the player's torso leans toward, based on how hard you're strafing relative to the camera; bigger = leans more dramatically, this one is safe to raise a lot
    },

    Animation = require(game:GetService("ReplicatedStorage").Shared.MountVisuals.ShenronDragon.Settings)
}
