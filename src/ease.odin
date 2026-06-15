package main

import "core:math/ease"

Ease_Kind :: enum { Linear, QuadInOut, CubicInOut, BackOut, ElasticOut, BounceOut }

EASE_NAMES := [Ease_Kind]string{
    .Linear     = "Linear",
    .QuadInOut  = "Quad InOut",
    .CubicInOut = "Cubic InOut",
    .BackOut    = "Back Out",
    .ElasticOut = "Elastic Out",
    .BounceOut  = "Bounce Out",
}

EASE_CORE := [Ease_Kind]ease.Ease{
    .Linear     = .Linear,
    .QuadInOut  = .Quadratic_In_Out,
    .CubicInOut = .Cubic_In_Out,
    .BackOut    = .Back_Out,
    .ElasticOut = .Elastic_Out,
    .BounceOut  = .Bounce_Out,
}

ease_pick :: proc() -> Ease_Kind {
    return Ease_Kind(clamp(int(param(.Ease_Pick)), 0, len(Ease_Kind) - 1))
}

ease_at :: proc(k: Ease_Kind, t: f32) -> f32 {
    return ease.ease(EASE_CORE[k], t)
}
