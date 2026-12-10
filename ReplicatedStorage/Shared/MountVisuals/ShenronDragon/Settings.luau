return {
    TrailSpacing = 0.55, -- studs between samples of the route the dragon has flown
    FollowResponse = 14, -- how quickly a segment follows its point on the route
    MaxRootBendDegrees = 55,
    MaxJointBendDegrees = 28, -- prevents sharp kinks between neighboring segments
    LateralAmplitude = 3.2, -- side-to-side wave displacement in studs, strongest near the tail
    VerticalAmplitude = 1.1,
    BaseFrequency = 0.24,
    MaxFrequencyBoost = 0.32,
    WaveCount = 1.15,
    IdleAmplitudeRatio = 0.45,
    SpeedResponse = 5,
    IdleSpeedThreshold = 0.025, -- ignore hover lift and small stationary corrections
    IdleDelay = 0.7, -- pause before gently relaxing the flight curve
    IdleStraightenResponse = 0.3, -- slower values take longer to straighten while hovering
    MountBlendTime = 0.8, -- ease the waves and limb pose in when the mount appears
    NeckAmplitudeDegrees = 1.5,
    HeadTrackMaxPitchDegrees = 22,
    HeadTrackMaxYawDegrees = 32,
    HeadResponse = 7,
    ArmAmplitudeDegrees = 8,
    ArmRestBiasDegrees = -60,
    FingerCurlDegrees = 18,
    MaxAnimationDistance = 160,
    TeleportDistance = 60, -- reset the trail after a teleport instead of stretching across the map
    ResetAfterSeconds = 0.5
}
