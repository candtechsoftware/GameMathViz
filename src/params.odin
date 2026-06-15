package main

import rl "vendor:raylib"

Param :: enum {
    A_X, A_Y, A_Z,

    B_X, B_Y, B_Z,

    Q_Axis_X, Q_Axis_Y, Q_Axis_Z,

    Q_Angle,

    Lerp_T,

    Fov, Near, Far, Aspect,

    Cam_Yaw, Cam_Pitch, Cam_Dist,

    Trig_Angle,

    Inv_Value,

    Atan2_X, Atan2_Y,

    Motion_T, Motion_Amp, Motion_Freq,

    Bez_T,

    Wave_T, Wave_Amp, Wave_Len, Wave_Steep, Wave_Dir, Wave_Count,

    Spring_Target, Spring_K, Spring_Damp,

    Boid_Count, Boid_Vision, Boid_Sep, Boid_Align, Boid_Cohesion, Boid_Speed,

    Ease_T, Ease_Pick,
}

PARAM_DEFAULTS :: [Param]f32{
    .A_X = 2, .A_Y = 1, .A_Z = 1,

    .B_X = 1, .B_Y = 2, .B_Z = 0,

    .Q_Axis_X = 0, .Q_Axis_Y = 1, .Q_Axis_Z = 0,

    .Q_Angle = 45,

    .Lerp_T = 0.5,

    .Fov = 60, .Near = 1, .Far = 8, .Aspect = 1.4,

    .Cam_Yaw = 0, .Cam_Pitch = 20, .Cam_Dist = 6,

    .Trig_Angle = 45,

    .Inv_Value = 0.5,

    .Atan2_X = 2, .Atan2_Y = 1.5,

    .Motion_T = 0, .Motion_Amp = 1, .Motion_Freq = 1,

    .Bez_T = 0.35,

    .Wave_T = 0, .Wave_Amp = 0.22, .Wave_Len = 2.4, .Wave_Steep = 0.7, .Wave_Dir = 35, .Wave_Count = 3,

    .Spring_Target = 2, .Spring_K = 60, .Spring_Damp = 0.4,

    .Boid_Count = 60, .Boid_Vision = 1.2, .Boid_Sep = 1.5, .Boid_Align = 1, .Boid_Cohesion = 1, .Boid_Speed = 1.5,

    .Ease_T = 0, .Ease_Pick = 1,
}

param :: proc "contextless" (p: Param) -> f32 {
    return app.params[p]
}

param_v2 :: proc "contextless" (p: Param) -> rl.Vector2 {
    return {app.params[p], app.params[Param(int(p) + 1)]}
}

param_v3 :: proc "contextless" (p: Param) -> rl.Vector3 {
    return {app.params[p], app.params[Param(int(p) + 1)], app.params[Param(int(p) + 2)]}
}
