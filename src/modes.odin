package main

import "core:fmt"
import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

Mode :: enum {
    Dot,
    Cross,
    Hadamard,
    Normalize,
    Quaternion,
    Frustum,
    Camera,
    Lerp,
    SinCos,
    Tan,
    Inverse,
    Atan2,
    Motion,
    Reflect,
    Bezier,
    Ease,
    Gerstner,
    Spring,
    Boids,
}

Category :: enum { Math, Sim }

CATEGORY_NAMES := [Category]string{ .Math = "Math", .Sim = "Sim" }

View :: enum { D2, D3 }

IN_2D   :: bit_set[View]{.D2}
IN_3D   :: bit_set[View]{.D3}
IN_BOTH :: bit_set[View]{.D2, .D3}

Anim :: struct {
    param:    Param,
    rate:     f32,
    wrap:     f32,
    on, off:  string,
    autoplay: bool,
}

Slider :: struct {
    param:  Param,
    label:  string,
    lo, hi: f32,
    color:  rl.Color,
    views:  bit_set[View],
}

Legend_Item :: struct {
    color: rl.Color,
    text:  string,
    views: bit_set[View],
}

Mode_Info :: struct {
    label:    string,
    category: Category,
    scene_2d: proc(),
    scene_3d: proc(),
    readout:  proc() -> (head, sub: string),
    update:   proc(dt: f32),
    reset:    proc(),
    home_2d:  rl.Vector2,
    anim:     Anim,
    legend:   []Legend_Item,
    sliders:  []Slider,
}

SLIDERS_AB := []Slider{
    {.A_X, "A.x", -3, 3, C_X, IN_BOTH},
    {.A_Y, "A.y", -3, 3, C_Y, IN_BOTH},
    {.A_Z, "A.z", -3, 3, C_Z, IN_3D},
    {.B_X, "B.x", -3, 3, C_X, IN_BOTH},
    {.B_Y, "B.y", -3, 3, C_Y, IN_BOTH},
    {.B_Z, "B.z", -3, 3, C_Z, IN_3D},
}

MODE_INFO := [Mode]Mode_Info{
    .Dot = {
        label    = "Dot",
        scene_2d = scene_dot_2d,
        scene_3d = scene_dot_3d,
        readout  = readout_dot,
        legend   = {
            {C_X,      "A vector",            IN_BOTH},
            {C_Z,      "B vector",            IN_BOTH},
            {C_ACCENT, "A projected onto B",  IN_BOTH},
        },
        sliders  = SLIDERS_AB,
    },
    .Cross = {
        label    = "Cross",
        scene_2d = scene_cross_2d,
        scene_3d = scene_cross_3d,
        readout  = readout_cross,
        legend   = {
            {C_X,      "A",                                 IN_BOTH},
            {C_Z,      "B",                                 IN_BOTH},
            {C_Y,      "signed area (green CCW, red CW)",   IN_2D},
            {C_RESULT, "A x B (perpendicular)",             IN_3D},
        },
        sliders  = SLIDERS_AB,
    },
    .Hadamard = {
        label    = "Hadamard",
        scene_2d = scene_hadamard_2d,
        scene_3d = scene_hadamard_3d,
        readout  = readout_hadamard,
        legend   = {
            {C_X,      "A",                        IN_BOTH},
            {C_Z,      "B",                        IN_BOTH},
            {C_RESULT, "A o B (per-axis product)", IN_BOTH},
        },
        sliders  = SLIDERS_AB,
    },
    .Normalize = {
        label    = "Normalize",
        scene_2d = scene_normalize_2d,
        scene_3d = scene_normalize_3d,
        readout  = readout_normalize,
        legend   = {
            {C_X,      "A",                    IN_BOTH},
            {C_ACCENT, "unit A on the sphere", IN_BOTH},
        },
        sliders  = {
            {.A_X, "A.x", -3, 3, C_X, IN_BOTH},
            {.A_Y, "A.y", -3, 3, C_Y, IN_BOTH},
            {.A_Z, "A.z", -3, 3, C_Z, IN_3D},
        },
    },
    .Quaternion = {
        label    = "Quaternion",
        scene_2d = scene_quaternion_2d,
        scene_3d = scene_quaternion_3d,
        readout  = readout_quaternion,
        legend   = {
            {C_X,      "original A", IN_BOTH},
            {C_RESULT, "rotated A",  IN_BOTH},
            {C_ACCENT, "swept arc",  IN_BOTH},
        },
        sliders  = {
            {.Q_Axis_X, "Axis X",      -1, 1,   C_X,      IN_3D},
            {.Q_Axis_Y, "Axis Y",      -1, 1,   C_Y,      IN_3D},
            {.Q_Axis_Z, "Axis Z",      -1, 1,   C_Z,      IN_3D},
            {.Q_Angle,  "Angle (deg)",  0, 360, C_ACCENT, IN_BOTH},
            {.A_X,      "A.x",         -3, 3,   C_X,      IN_BOTH},
            {.A_Y,      "A.y",         -3, 3,   C_Y,      IN_BOTH},
            {.A_Z,      "A.z",         -3, 3,   C_Z,      IN_3D},
        },
    },
    .Frustum = {
        label    = "Frustum",
        scene_2d = scene_frustum_2d,
        scene_3d = scene_frustum_3d,
        readout  = readout_frustum,
        home_2d  = {0, -3.5},
        legend   = {
            {C_Y,      "frustum edges",  IN_BOTH},
            {C_X,      "object in view", IN_BOTH},
            {C_ACCENT, "camera apex",    IN_BOTH},
        },
        sliders  = {
            {.Fov,    "FOV (deg)", 20,  120, C_ACCENT, IN_BOTH},
            {.Aspect, "Aspect",    0.5, 2.5, C_ACCENT, IN_3D},
            {.Near,   "Near",      0.5, 4,   C_ACCENT, IN_BOTH},
            {.Far,    "Far",       4,   14,  C_ACCENT, IN_BOTH},
        },
    },
    .Camera = {
        label    = "LookAt",
        scene_2d = scene_camera_2d,
        scene_3d = scene_camera_3d,
        readout  = readout_camera,
        legend   = {
            {C_X,      "right",             IN_BOTH},
            {C_Z,      "forward",           IN_BOTH},
            {C_ACCENT, "target (top-down)", IN_2D},
            {C_ACCENT, "up + target",       IN_3D},
        },
        sliders  = {
            {.Cam_Yaw,   "Yaw (deg)",   -180, 180, C_ACCENT, IN_BOTH},
            {.Cam_Pitch, "Pitch (deg)", -80,  80,  C_ACCENT, IN_3D},
            {.Cam_Dist,  "Distance",     2,   12,  C_ACCENT, IN_BOTH},
        },
    },
    .Lerp = {
        label    = "Lerp",
        scene_2d = scene_lerp_2d,
        scene_3d = scene_lerp_3d,
        readout  = readout_lerp,
        legend   = {
            {C_X,      "A",          IN_BOTH},
            {C_Z,      "B",          IN_BOTH},
            {C_ACCENT, "point at t", IN_BOTH},
        },
        sliders  = {
            {.A_X,    "A.x", -3, 3, C_X,      IN_BOTH},
            {.A_Y,    "A.y", -3, 3, C_Y,      IN_BOTH},
            {.A_Z,    "A.z", -3, 3, C_Z,      IN_3D},
            {.B_X,    "B.x", -3, 3, C_X,      IN_BOTH},
            {.B_Y,    "B.y", -3, 3, C_Y,      IN_BOTH},
            {.B_Z,    "B.z", -3, 3, C_Z,      IN_3D},
            {.Lerp_T, "T",    0, 1, C_ACCENT, IN_BOTH},
        },
    },
    .SinCos = {
        label    = "Sin/Cos",
        scene_2d = scene_sincos_2d,
        scene_3d = scene_sincos_3d,
        readout  = readout_sincos,
        home_2d  = {0.8, 0},
        anim     = {.Trig_Angle, 90, 720, "Pause", "Animate", false},
        legend   = {
            {C_X,      "cos leg + curve", IN_BOTH},
            {C_Y,      "sin leg + curve", IN_BOTH},
            {C_ACCENT, "angle / radius",  IN_BOTH},
        },
        sliders  = {
            {.Trig_Angle, "Angle (deg)", 0, 720, C_ACCENT, IN_BOTH},
        },
    },
    .Tan = {
        label    = "Tan",
        scene_2d = scene_tan_2d,
        scene_3d = scene_tan_3d,
        readout  = readout_tan,
        home_2d  = {0.8, 0},
        anim     = {.Trig_Angle, 90, 720, "Pause", "Animate", false},
        legend   = {
            {C_ACCENT, "radius at angle",          IN_BOTH},
            {C_RESULT, "tan segment + curve",      IN_BOTH},
            {C_DIM,    "tangent line, asymptotes", IN_BOTH},
        },
        sliders  = {
            {.Trig_Angle, "Angle (deg)", 0, 720, C_ACCENT, IN_BOTH},
        },
    },
    .Inverse = {
        label    = "Asin/Acos",
        scene_2d = scene_inverse_2d,
        scene_3d = scene_inverse_3d,
        readout  = readout_inverse,
        legend   = {
            {C_Y,      "y = value",            IN_BOTH},
            {C_ACCENT, "asin angle [-90, 90]", IN_BOTH},
            {C_X,      "x = value",            IN_BOTH},
            {C_RESULT, "acos angle [0, 180]",  IN_BOTH},
        },
        sliders  = {
            {.Inv_Value, "value", -1, 1, C_Y, IN_BOTH},
        },
    },
    .Atan2 = {
        label    = "Atan2",
        scene_2d = scene_atan2_2d,
        scene_3d = scene_atan2_3d,
        readout  = readout_atan2,
        legend   = {
            {C_ACCENT, "P and atan2 angle",     IN_2D},
            {C_DIM,    "naive atan(y/x) ghost", IN_2D},
            {C_ACCENT, "direction + yaw arc",   IN_3D},
            {C_RESULT, "ground projection",     IN_3D},
            {C_Z,      "forward (+z)",          IN_3D},
        },
        sliders  = {
            {.Atan2_X, "P.x",   -3, 3, C_X, IN_2D},
            {.Atan2_Y, "P.y",   -3, 3, C_Y, IN_2D},
            {.A_X,     "dir.x", -3, 3, C_X, IN_3D},
            {.A_Y,     "dir.y", -3, 3, C_Y, IN_3D},
            {.A_Z,     "dir.z", -3, 3, C_Z, IN_3D},
        },
    },
    .Motion = {
        label    = "Sine Motion",
        scene_2d = scene_motion_2d,
        scene_3d = scene_motion_3d,
        readout  = readout_motion,
        anim     = {.Motion_T, 1, 0, "Pause", "Play", true},
        legend   = {
            {C_Y,      "bob: y = A sin(ft)",          IN_BOTH},
            {C_ACCENT, "orbit: A(cos ft, sin ft)",    IN_BOTH},
            {C_RESULT, "figure-8: (sin ft, sin 2ft)", IN_BOTH},
        },
        sliders  = {
            {.Motion_Amp,  "Amplitude", 0,   2, C_ACCENT, IN_BOTH},
            {.Motion_Freq, "Frequency", 0.2, 4, C_ACCENT, IN_BOTH},
        },
    },
    .Reflect = {
        label    = "Reflect",
        scene_2d = scene_reflect_2d,
        scene_3d = scene_reflect_3d,
        readout  = readout_reflect,
        legend   = {
            {C_X,      "incoming v",        IN_BOTH},
            {C_Y,      "surface normal n",  IN_BOTH},
            {C_RESULT, "r = v - 2(v.n)n",   IN_BOTH},
        },
        sliders  = {
            {.A_X, "V.x", -3, 3, C_X, IN_BOTH},
            {.A_Y, "V.y", -3, 3, C_Y, IN_BOTH},
            {.A_Z, "V.z", -3, 3, C_Z, IN_3D},
            {.B_X, "N.x", -3, 3, C_X, IN_BOTH},
            {.B_Y, "N.y", -3, 3, C_Y, IN_BOTH},
            {.B_Z, "N.z", -3, 3, C_Z, IN_3D},
        },
    },
    .Bezier = {
        label    = "Bezier",
        scene_2d = scene_bezier_2d,
        scene_3d = scene_bezier_3d,
        readout  = readout_bezier,
        anim     = {.Bez_T, 0.35, 1, "Stop", "Animate", false},
        legend   = {
            {C_X,      "P1 / P2 handles",      IN_BOTH},
            {C_Z,      "de casteljau level 1", IN_BOTH},
            {C_RESULT, "level 2",              IN_BOTH},
            {C_ACCENT, "curve + point at t",   IN_BOTH},
        },
        sliders  = {
            {.A_X,   "P1.x", -3, 3, C_X,      IN_BOTH},
            {.A_Y,   "P1.y", -3, 3, C_Y,      IN_BOTH},
            {.A_Z,   "P1.z", -3, 3, C_Z,      IN_3D},
            {.B_X,   "P2.x", -3, 3, C_X,      IN_BOTH},
            {.B_Y,   "P2.y", -3, 3, C_Y,      IN_BOTH},
            {.B_Z,   "P2.z", -3, 3, C_Z,      IN_3D},
            {.Bez_T, "t",     0, 1, C_ACCENT, IN_BOTH},
        },
    },
    .Gerstner = {
        label    = "Gerstner",
        category = .Sim,
        scene_2d = scene_gerstner_2d,
        scene_3d = scene_gerstner_3d,
        readout  = readout_gerstner,
        anim     = {.Wave_T, 1, math.TAU * 1000, "Pause", "Animate", true},
        legend   = {
            {C_Z,      "ocean surface",          IN_BOTH},
            {C_ACCENT, "wave crest height",      IN_BOTH},
            {C_DIM,    "rest level (y = 0)",     IN_BOTH},
        },
        sliders  = {
            {.Wave_Amp,   "Amplitude",  0.02, 0.6,  C_ACCENT, IN_BOTH},
            {.Wave_Len,   "Wavelength", 0.6,  6,    C_Z,      IN_BOTH},
            {.Wave_Steep, "Steepness",  0,    1,    C_ACCENT, IN_BOTH},
            {.Wave_Dir,   "Direction",  0,    360,  C_X,      IN_BOTH},
            {.Wave_Count, "Wave count", 1,    4,    C_DIM,    IN_BOTH},
        },
    },
    .Spring = {
        label    = "Spring",
        category = .Sim,
        scene_2d = scene_spring_2d,
        scene_3d = scene_spring_3d,
        readout  = readout_spring,
        update   = update_spring,
        reset    = reset_spring,
        legend   = {
            {C_ACCENT, "mass (current position)", IN_BOTH},
            {C_RESULT, "target",                  IN_BOTH},
            {C_Z,      "response trail",          IN_2D},
            {C_DIM,    "rest spring",             IN_BOTH},
        },
        sliders  = {
            {.Spring_Target, "Target",     -3, 3,   C_RESULT, IN_BOTH},
            {.Spring_K,      "Stiffness",   1, 200,  C_ACCENT, IN_BOTH},
            {.Spring_Damp,   "Damping (z)", 0, 2,    C_Y,      IN_BOTH},
        },
    },
    .Ease = {
        label    = "Easing",
        scene_2d = scene_ease_2d,
        scene_3d = scene_ease_3d,
        readout  = readout_ease,
        anim     = {.Ease_T, 0.5, 1, "Pause", "Animate", true},
        legend   = {
            {C_ACCENT, "picked curve", IN_BOTH},
            {C_RESULT, "eased object", IN_BOTH},
            {C_Z,      "other curves", IN_2D},
        },
        sliders  = {
            {.Ease_Pick, "Curve (0-5)", 0, 5, C_ACCENT, IN_BOTH},
            {.Ease_T,    "t",           0, 1, C_RESULT, IN_BOTH},
        },
    },
    .Boids = {
        label    = "Boids",
        category = .Sim,
        scene_2d = scene_boids_2d,
        scene_3d = scene_boids_3d,
        readout  = readout_boids,
        update   = update_boids,
        reset    = reset_boids,
        legend   = {
            {C_Z,      "boids",                IN_BOTH},
            {C_ACCENT, "focus boid + vision",  IN_BOTH},
            {C_X,      "separation",           IN_BOTH},
            {C_Y,      "alignment",            IN_BOTH},
            {C_RESULT, "cohesion",             IN_BOTH},
        },
        sliders  = {
            {.Boid_Count,    "Count",      10,  1000, C_DIM,    IN_BOTH},
            {.Boid_Vision,   "Vision",     0.4, 3,   C_ACCENT, IN_BOTH},
            {.Boid_Sep,      "Separation", 0,   3,   C_X,      IN_BOTH},
            {.Boid_Align,    "Alignment",  0,   3,   C_Y,      IN_BOTH},
            {.Boid_Cohesion, "Cohesion",   0,   3,   C_RESULT, IN_BOTH},
            {.Boid_Speed,    "Speed",      0.3, 4,   C_Z,      IN_BOTH},
        },
    },
}

vec_str :: proc(v: rl.Vector3, d3: bool) -> string {
    if d3 do return fmt.tprintf("(%.2f, %.2f, %.2f)", v.x, v.y, v.z)
    return fmt.tprintf("(%.2f, %.2f)", v.x, v.y)
}

readout_dot :: proc() -> (string, string) {
    a, b := param_v3(.A_X), param_v3(.B_X)
    d := app.view == .D2 ? linalg.dot(a.xy, b.xy) : linalg.dot(a, b)
    sense := d > 0.05 ? "aligned" : d < -0.05 ? "opposed" : "perpendicular"
    return fmt.tprintf("A . B = %.2f", d), sense
}

readout_cross :: proc() -> (string, string) {
    a, b := param_v3(.A_X), param_v3(.B_X)
    if app.view == .D2 {
        cr2 := linalg.cross(a.xy, b.xy)
        return fmt.tprintf("A x B = %.2f  (signed area)", cr2),
               cr2 >= 0 ? "positive: B is CCW from A" : "negative: B is CW from A"
    }
    cr := linalg.cross(a, b)
    return fmt.tprintf("A x B = (%.2f, %.2f, %.2f)", cr.x, cr.y, cr.z),
           fmt.tprintf("|A x B| = %.2f  (parallelogram area)", linalg.length(cr))
}

readout_hadamard :: proc() -> (string, string) {
    a, b := param_v3(.A_X), param_v3(.B_X)
    if app.view == .D2 {
        c := a.xy * b.xy
        return fmt.tprintf("A o B = (%.2f, %.2f)", c.x, c.y),
               "each axis: c.i = a.i * b.i  (component-wise)"
    }
    c := a * b
    return fmt.tprintf("A o B = (%.2f, %.2f, %.2f)", c.x, c.y, c.z),
           "each axis: c.i = a.i * b.i  (component-wise)"
}

readout_normalize :: proc() -> (string, string) {
    a := param_v3(.A_X)
    if app.view == .D2 {
        n := linalg.normalize0(a.xy)
        return fmt.tprintf("|A| = %.2f", linalg.length(a.xy)),
               fmt.tprintf("unit -> %s", vec_str({n.x, n.y, 0}, false))
    }
    n := linalg.normalize0(a)
    return fmt.tprintf("|A| = %.2f", linalg.length(a)),
           fmt.tprintf("unit -> %s", vec_str(n, true))
}

readout_quaternion :: proc() -> (string, string) {
    if app.view == .D2 {
        return fmt.tprintf("rotate %.0f deg: x' = x cos - y sin,  y' = x sin + y cos", param(.Q_Angle)),
               "2D rotation: what a quaternion does, one axis at a time"
    }
    h := math.to_radians(param(.Q_Angle)) * 0.5
    return fmt.tprintf("w = cos = %.2f    xyz scale = sin = %.2f", math.cos(h), math.sin(h)),
           "four numbers built from the half-angle"
}

readout_frustum :: proc() -> (string, string) {
    t := math.tan(math.to_radians(param(.Fov)) * 0.5)
    if app.view == .D2 {
        return fmt.tprintf("far width: %.1f", 2 * t * param(.Far)),
               "top-down: width = 2 * far * tan(fov/2)"
    }
    return fmt.tprintf("far plane: %.1f x %.1f", 2 * t * param(.Far) * param(.Aspect), 2 * t * param(.Far)),
           "red cube sits inside the view volume"
}

readout_camera :: proc() -> (string, string) {
    if app.view == .D2 {
        return "top-down: forward & right from yaw", "pitch needs the 3D view"
    }
    return "right / forward / up basis", "each axis built from a cross product"
}

readout_lerp :: proc() -> (string, string) {
    t := param(.Lerp_T)
    p := math.lerp(param_v3(.A_X), param_v3(.B_X), t)
    head := fmt.tprintf("P(t) = A + (B - A)t  = %s", vec_str(p, app.view == .D3))
    return head, fmt.tprintf("t = %.2f  (%.0f%% from A to B)", t, t * 100)
}

readout_sincos :: proc() -> (string, string) {
    a := math.to_radians(param(.Trig_Angle))
    sub := app.view == .D3 ? "the helix's two shadows are sin and cos" :
                             fmt.tprintf("theta = %.0f deg = %.2f rad", param(.Trig_Angle), a)
    return fmt.tprintf("sin = % .3f    cos = % .3f", math.sin(a), math.cos(a)), sub
}

readout_tan :: proc() -> (string, string) {
    a := math.to_radians(param(.Trig_Angle))
    c := math.cos(a)
    if abs(c) < 1e-3 do return "tan = undefined", "cos = 0: vertical asymptote"
    return fmt.tprintf("tan = sin/cos = % .3f", math.tan(a)),
           fmt.tprintf("sin = % .3f    cos = % .3f", math.sin(a), c)
}

readout_inverse :: proc() -> (string, string) {
    v := param(.Inv_Value)
    return fmt.tprintf("asin(%.2f) = %.1f deg    acos(%.2f) = %.1f deg",
               v, math.to_degrees(math.asin(v)), v, math.to_degrees(math.acos(v))),
           "asin maps y -> angle, acos maps x -> angle"
}

readout_atan2 :: proc() -> (string, string) {
    if app.view == .D3 {
        v := param_v3(.A_X)
        yaw := math.to_degrees(math.atan2(v.x, v.z))
        pitch := math.to_degrees(math.atan2(v.y, math.sqrt(v.x * v.x + v.z * v.z)))
        return fmt.tprintf("yaw = atan2(x, z) = %.1f deg", yaw),
               fmt.tprintf("pitch = atan2(y, |xz|) = %.1f deg", pitch)
    }
    p := param_v2(.Atan2_X)
    a := math.to_degrees(math.atan2(p.y, p.x))
    naive := math.to_degrees(naive_atan(p))
    quad := p.x >= 0 ? (p.y >= 0 ? "I" : "IV") : (p.y >= 0 ? "II" : "III")
    return fmt.tprintf("atan2(y, x) = %.1f deg", a),
           fmt.tprintf("atan(y/x) = %.1f deg  (quadrant %s)", naive, quad)
}

readout_motion :: proc() -> (string, string) {
    return fmt.tprintf("y = %.2f * sin(%.2f t)", param(.Motion_Amp), param(.Motion_Freq)),
           fmt.tprintf("t = %.1f s   sin drives bob, orbit, figure-8", param(.Motion_T))
}

readout_reflect :: proc() -> (string, string) {
    v := param_v3(.A_X)
    n := linalg.normalize0(param_v3(.B_X))
    if app.view == .D2 {
        v.z = 0
        n = linalg.normalize0(rl.Vector3{param(.B_X), param(.B_Y), 0})
    }
    r := linalg.reflect(v, n)
    head := fmt.tprintf("r = %s", vec_str(r, app.view == .D3))
    return head, fmt.tprintf("r = v - 2(v.n)n    v.n = %.2f", linalg.dot(v, n))
}

readout_bezier :: proc() -> (string, string) {
    t := param(.Bez_T)
    p := bezier_point(BEZ_P0, param_v3(.A_X), param_v3(.B_X), BEZ_P3, t)
    head := fmt.tprintf("P(%.2f) = %s", t, vec_str(p, app.view == .D3))
    return head, "cubic bezier via de casteljau lerps"
}

readout_gerstner :: proc() -> (string, string) {
    lambda := param(.Wave_Len)
    c := math.sqrt(GERSTNER_G * lambda / math.TAU)
    return fmt.tprintf("y = sum A_i * sin(k_i . x - w_i t)   (%d waves)", int(param(.Wave_Count))),
           fmt.tprintf("lambda = %.2f -> crest speed c = sqrt(g.lambda/2pi) = %.2f", lambda, c)
}

readout_spring :: proc() -> (string, string) {
    z := param(.Spring_Damp)
    regime := z < 0.98 ? "underdamped: overshoots & rings" :
              z > 1.02 ? "overdamped: crawls in, no overshoot" :
                         "critically damped: fastest settle, no overshoot"
    return fmt.tprintf("a = -k(x - target) - 2z*sqrt(k)*v    k = %.0f, z = %.2f", param(.Spring_K), z),
           regime
}

readout_ease :: proc() -> (string, string) {
    pick := ease_pick()
    t := param(.Ease_T)
    return fmt.tprintf("%s:  f(%.2f) = %.2f", EASE_NAMES[pick], t, ease_at(pick, t)),
           "same t, different arrival: out-eases overshoot then settle"
}

readout_boids :: proc() -> (string, string) {
    count := min(int(param(.Boid_Count)), MAX_BOIDS)
    return fmt.tprintf("%d boids: steer = sep*%.1f + align*%.1f + coh*%.1f",
               count, param(.Boid_Sep), param(.Boid_Align), param(.Boid_Cohesion)),
           fmt.tprintf("focus boid sees %d neighbours within %.1f", sim.boid0_n, param(.Boid_Vision))
}
