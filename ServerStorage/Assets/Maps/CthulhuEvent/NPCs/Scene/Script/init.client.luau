for i, v in { script.Parent.iVorras, script.Parent.ghouldiary } do
    local animator = v.AnimationController.Animator
    local track = animator:LoadAnimation(script.Animation)
    track.Looped = true
    track:Play()
end
