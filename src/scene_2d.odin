package main

import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

C_CIRCLE   :: rl.Color{58, 74, 94, 255}
X_SCALE    :: f32(0.5)
GRAPH_SPAN :: f32(math.TAU * 2)

t2 :: proc(n: f32) -> f32 { return px(n) / app.cam2d_zoom }

v2 :: proc "contextless" (v: rl.Vector3) -> rl.Vector2 { return {v.x, -v.y} }

scene_grid_2d :: proc(cam: rl.Camera2D) {
    tl := rl.GetScreenToWorld2D({0, 0}, cam)
    br := rl.GetScreenToWorld2D({f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())}, cam)
    thin := t2(1)
    sub  := fade(C_GRID, 110)

    step :: f32(0.5)
    for i in i32(math.floor(tl.x / step)) ..= i32(math.ceil(br.x / step)) {
        x := f32(i) * step
        push_line_2d({x, tl.y}, {x, br.y}, thin, i % 2 == 0 ? C_GRID : sub)
    }
    for i in i32(math.floor(tl.y / step)) ..= i32(math.ceil(br.y / step)) {
        y := f32(i) * step
        push_line_2d({tl.x, y}, {br.x, y}, thin, i % 2 == 0 ? C_GRID : sub)
    }
    push_line_2d({tl.x, 0}, {br.x, 0}, t2(2), C_CIRCLE)
    push_line_2d({0, tl.y}, {0, br.y}, t2(2), C_CIRCLE)
}

scene_sincos_2d :: proc() {
    cc  := rl.Vector2{-2.5, 0}
    ang := math.to_radians(param(.Trig_Angle))
    s, c := math.sin(ang), math.cos(ang)
    p := cc + rl.Vector2{c, -s}

    push_arc_2d(cc, 1, 0, math.TAU, t2(2), C_CIRCLE)
    push_line_2d(cc, {p.x, cc.y}, t2(3), C_X)
    push_line_2d({p.x, cc.y}, p, t2(3), C_Y)
    push_line_2d(cc, p, t2(2), C_ACCENT)
    push_arc_2d(cc, 0.25, 0, ang, t2(2), C_ACCENT)
    push_circle_2d(p, t2(5), C_ACCENT)

    STEPS :: 256
    prev_s, prev_c: rl.Vector2
    for i in 0 ..= STEPS {
        a := GRAPH_SPAN * f32(i) / STEPS
        ps := rl.Vector2{a * X_SCALE, -math.sin(a)}
        pc := rl.Vector2{a * X_SCALE, -math.cos(a)}
        if i > 0 {
            push_line_2d(prev_s, ps, t2(2), C_Y)
            push_line_2d(prev_c, pc, t2(2), C_X)
        }
        prev_s, prev_c = ps, pc
    }

    gx := ang * X_SCALE
    ms := rl.Vector2{gx, -s}
    push_line_2d({gx, -1.1}, {gx, 1.1}, t2(1), C_DIM)
    push_line_2d(p, ms, t2(1), fade(C_DIM, 120))
    push_circle_2d(ms, t2(4), C_Y)
    push_circle_2d({gx, -c}, t2(4), C_X)
}

scene_tan_2d :: proc() {
    cc  := rl.Vector2{-2.5, 0}
    ang := math.to_radians(param(.Trig_Angle))
    s, c := math.sin(ang), math.cos(ang)
    p := cc + rl.Vector2{c, -s}
    tan_x := cc.x + 1

    push_arc_2d(cc, 1, 0, math.TAU, t2(2), C_CIRCLE)
    push_line_2d({tan_x, -2.2}, {tan_x, 2.2}, t2(2), C_DIM)
    push_line_2d(cc, p, t2(2), C_ACCENT)
    push_circle_2d(p, t2(4), C_ACCENT)
    if abs(c) > 1e-3 {
        t := s / c
        if abs(t) < 6 {
            tp := rl.Vector2{tan_x, -t}
            push_line_2d(cc, tp, t2(1), fade(C_DIM, 150))
            push_line_2d({tan_x, 0}, tp, t2(3), C_RESULT)
            push_circle_2d(tp, t2(4), C_RESULT)
        }
    }

    STEPS :: 512
    prev: rl.Vector2
    prev_ok := false
    for i in 0 ..= STEPS {
        a  := GRAPH_SPAN * f32(i) / STEPS
        cv := math.cos(a)
        t  := math.sin(a) / cv
        if abs(cv) < 0.02 || abs(t) > 4 {
            prev_ok = false
            continue
        }
        pt := rl.Vector2{a * X_SCALE, -t}
        if prev_ok do push_line_2d(prev, pt, t2(2), C_RESULT)
        prev = pt
        prev_ok = true
    }
    for k in 0 ..< 4 {
        ax := (math.PI * 0.5 + f32(k) * math.PI) * X_SCALE
        push_dashed_v_2d(ax, -4, 4, t2(1), C_DIM)
    }
    if abs(c) > 1e-3 && abs(s / c) < 4 {
        push_circle_2d({ang * X_SCALE, -s / c}, t2(4), C_RESULT)
    }
}

scene_inverse_2d :: proc() {
    v  := param(.Inv_Value)
    a1 := math.asin(v)
    a2 := math.acos(v)

    push_arc_2d({0, 0}, 1, 0, math.TAU, t2(2), C_CIRCLE)
    push_arc_2d({0, 0}, 1, -math.PI * 0.5, math.PI * 0.5, t2(5), fade(C_ACCENT, 70))
    push_arc_2d({0, 0}, 1.04, 0, math.PI, t2(5), fade(C_RESULT, 70))

    push_line_2d({-1.6, -v}, {1.6, -v}, t2(2), C_Y)
    p1 := rl.Vector2{math.cos(a1), -v}
    push_line_2d({0, 0}, p1, t2(2), C_ACCENT)
    push_arc_2d({0, 0}, 0.35, 0, a1, t2(3), C_ACCENT)
    push_circle_2d(p1, t2(5), C_ACCENT)

    push_line_2d({v, -1.6}, {v, 1.6}, t2(2), C_X)
    p2 := rl.Vector2{v, -math.sin(a2)}
    push_line_2d({0, 0}, p2, t2(2), C_RESULT)
    push_arc_2d({0, 0}, 0.5, 0, a2, t2(3), C_RESULT)
    push_circle_2d(p2, t2(5), C_RESULT)
}

scene_dot_2d :: proc() {
    va, vb := param_v3(.A_X), param_v3(.B_X)
    a, b := va.xy, vb.xy
    push_arrow_2d({0, 0}, v2(va), C_X, t2(3))
    push_arrow_2d({0, 0}, v2(vb), C_Z, t2(3))
    bl := linalg.length(b)
    if bl > 1e-4 {
        bd := b / bl
        proj := bd * linalg.dot(a, bd)
        pc := rl.Vector2{proj.x, -proj.y}
        push_line_2d(v2(va), pc, t2(1), C_ACCENT)
        push_arrow_2d({0, 0}, pc, C_ACCENT, t2(2))
        push_circle_2d(pc, t2(5), C_ACCENT)
    }
}

scene_cross_2d :: proc() {
    va, vb := param_v3(.A_X), param_v3(.B_X)
    o := rl.Vector2{0, 0}
    a := v2(va)
    b := v2(vb)
    s := a + b
    cross := linalg.cross(va.xy, vb.xy)
    base := cross >= 0 ? C_Y : C_X
    fill := fade(base, 45)
    push_tri_2d(o, a, s, fill)
    push_tri_2d(o, s, b, fill)
    push_line_2d(a, s, t2(1), C_DIM)
    push_line_2d(b, s, t2(1), C_DIM)
    push_arrow_2d(o, a, C_X, t2(3))
    push_arrow_2d(o, b, C_Z, t2(3))
}

hadamard_tick_2d :: proc(dir: rl.Vector2, v: f32, col: rl.Color) {
    if abs(v) < 1e-3 do return
    p    := dir * v
    perp := rl.Vector2{-dir.y, dir.x} * t2(8)
    push_line_2d(p - perp, p + perp, t2(3), col)
}

scene_hadamard_2d :: proc() {
    va, vb := param_v3(.A_X), param_v3(.B_X)
    a := va.xy
    b := vb.xy
    c := a * b                             
    cc := rl.Vector2{c.x, -c.y}

    push_line_2d(cc, {c.x, 0},  t2(1), fade(C_DIM, 120))   
    push_line_2d(cc, {0, -c.y}, t2(1), fade(C_DIM, 120))   

    push_arrow_2d({0, 0}, v2(va), C_X, t2(3))
    push_arrow_2d({0, 0}, v2(vb), C_Z, t2(3))
    push_arrow_2d({0, 0}, cc, C_RESULT, t2(3))
    push_circle_2d(cc, t2(5), C_RESULT)

    
    hadamard_tick_2d({1, 0}, a.x, C_X);  hadamard_tick_2d({1, 0}, b.x, C_Z);  hadamard_tick_2d({1, 0}, c.x, C_RESULT)
    hadamard_tick_2d({0, -1}, a.y, C_X); hadamard_tick_2d({0, -1}, b.y, C_Z); hadamard_tick_2d({0, -1}, c.y, C_RESULT)
}

scene_normalize_2d :: proc() {
    a := v2(param_v3(.A_X))
    push_arc_2d({0, 0}, 1, 0, math.TAU, t2(2), C_CIRCLE)
    push_arrow_2d({0, 0}, a, C_X, t2(3))
    l := linalg.length(a)
    if l > 1e-4 {
        n := a / l
        push_arrow_2d({0, 0}, n, C_ACCENT, t2(3))
        push_circle_2d(n, t2(5), C_ACCENT)
    }
}

scene_lerp_2d :: proc() {
    a := v2(param_v3(.A_X))
    b := v2(param_v3(.B_X))
    push_line_2d(a, b, t2(2), C_DIM)
    push_arrow_2d({0, 0}, a, C_X, t2(3))
    push_arrow_2d({0, 0}, b, C_Z, t2(3))
    p := math.lerp(a, b, param(.Lerp_T))
    push_line_2d(a, p, t2(3), C_ACCENT)
    push_circle_2d(p, t2(6), C_ACCENT)
}

scene_quaternion_2d :: proc() {
    ang := math.to_radians(param(.Q_Angle))
    a := param_v2(.A_X)
    rot := rl.Vector2{
        a.x * math.cos(ang) - a.y * math.sin(ang),
        a.x * math.sin(ang) + a.y * math.cos(ang),
    }
    l := linalg.length(a)
    if l < 1e-4 do return
    a0 := math.atan2(a.y, a.x)

    push_arc_2d({0, 0}, l, 0, math.TAU, t2(1), C_CIRCLE)
    push_arrow_2d({0, 0}, {a.x, -a.y}, C_X, t2(3))
    push_arrow_2d({0, 0}, {rot.x, -rot.y}, C_RESULT, t2(3))
    push_arc_2d({0, 0}, l, a0, a0 + ang, t2(2), C_ACCENT)
}

scene_frustum_2d :: proc() {
    fov, near, far := param(.Fov), param(.Near), param(.Far)
    half := math.to_radians(fov) * 0.5
    edge := rl.Vector2{math.sin(half), -math.cos(half)}  

    push_line_2d({0, 0}, {-edge.x, edge.y} * (far / math.cos(half)), t2(2), C_Y)
    push_line_2d({0, 0}, edge * (far / math.cos(half)), t2(2), C_Y)
    nh := near * math.tan(half)
    fh := far * math.tan(half)
    push_line_2d({-nh, -near}, {nh, -near}, t2(2), C_Y)
    push_line_2d({-fh, -far}, {fh, -far}, t2(2), C_Y)

    mid := (near + far) * 0.5
    push_rect_2d({-0.3, -mid - 0.3}, {0.6, 0.6}, fade(C_X, 200))
    push_arc_2d({0, 0}, 0.8, math.PI * 0.5 - half, math.PI * 0.5 + half, t2(2), C_ACCENT)
    push_circle_2d({0, 0}, t2(6), C_ACCENT)
}

scene_camera_2d :: proc() {
    yaw := math.to_radians(param(.Cam_Yaw))
    eye_m := rl.Vector2{math.sin(yaw), math.cos(yaw)} * param(.Cam_Dist) * 0.4
    eye := rl.Vector2{eye_m.x, -eye_m.y}

    push_circle_2d({0, 0}, t2(9), C_KNOB)
    push_circle_2d({0, 0}, t2(5), C_ACCENT)
    push_line_2d(eye, {0, 0}, t2(1), C_DIM)

    fwd_m := linalg.normalize0(-eye_m)
    right_m := rl.Vector2{-fwd_m.y, fwd_m.x}  
    push_arrow_2d(eye, eye + {fwd_m.x, -fwd_m.y}, C_Z, t2(3))
    push_arrow_2d(eye, eye + {right_m.x, -right_m.y}, C_X, t2(3))
    push_circle_2d(eye, t2(5), C_DIM)
}

motion_bob   :: proc(amp, t: f32) -> rl.Vector2 { return {-3, -amp * math.sin(t)} }
motion_orbit :: proc(amp, t: f32) -> rl.Vector2 { return rl.Vector2{math.cos(t), -math.sin(t)} * amp * 0.8 }
motion_fig8  :: proc(amp, t: f32) -> rl.Vector2 { return {3 + amp * math.sin(t), -amp * 0.5 * math.sin(2 * t)} }

scene_motion_2d :: proc() {
    t   := param(.Motion_T) * param(.Motion_Freq)
    amp := param(.Motion_Amp)

    push_line_2d({-3, -amp}, {-3, amp}, t2(1), C_CIRCLE)
    push_arc_2d({0, 0}, amp * 0.8, 0, math.TAU, t2(1), C_CIRCLE)

    TRAIL :: 64
    SPAN  :: f32(2.5)
    fns  := [3]proc(amp, t: f32) -> rl.Vector2{motion_bob, motion_orbit, motion_fig8}
    cols := [3]rl.Color{C_Y, C_ACCENT, C_RESULT}
    for fn, k in fns {
        col := cols[k]
        prev: rl.Vector2
        for i in 0 ..= TRAIL {
            tt := t - SPAN + SPAN * f32(i) / TRAIL
            p := fn(amp, tt)
            if i > 0 {
                push_line_2d(prev, p, t2(2), fade(col, u8(140 * f32(i) / TRAIL)))
            }
            prev = p
        }
        push_circle_2d(fn(amp, t), t2(7), col)
    }
}

scene_reflect_2d :: proc() {
    v := param_v2(.A_X)
    n := linalg.normalize0(param_v2(.B_X))
    if linalg.length(n) < 1e-3 do n = {0, 1}
    r := linalg.reflect(v, n)

    vc := rl.Vector2{v.x, -v.y}
    nc := rl.Vector2{n.x, -n.y}
    rc := rl.Vector2{r.x, -r.y}
    tang := rl.Vector2{-nc.y, nc.x}

    push_line_2d(-tang * 2, tang * 2, t2(3), C_DIM)
    push_line_2d({0, 0}, vc, t2(1), fade(C_DIM, 120))
    push_arrow_2d(-vc, {0, 0}, C_X, t2(3))
    push_arrow_2d({0, 0}, nc * 1.2, C_Y, t2(3))
    push_arrow_2d({0, 0}, rc, C_RESULT, t2(3))
}

scene_bezier_2d :: proc() {
    p0, p1, p2, p3 := BEZ_P0, param_v3(.A_X), param_v3(.B_X), BEZ_P3

    push_line_2d(v2(p0), v2(p1), t2(1), C_DIM)
    push_line_2d(v2(p1), v2(p2), t2(1), C_DIM)
    push_line_2d(v2(p2), v2(p3), t2(1), C_DIM)
    push_circle_2d(v2(p0), t2(5), C_DIM)
    push_circle_2d(v2(p3), t2(5), C_DIM)
    push_circle_2d(v2(p1), t2(5), C_X)
    push_circle_2d(v2(p2), t2(5), C_X)

    STEPS :: 96
    prev := v2(p0)
    for i in 1 ..= STEPS {
        p := v2(bezier_point(p0, p1, p2, p3, f32(i) / STEPS))
        push_line_2d(prev, p, t2(2), C_ACCENT)
        prev = p
    }

    t := param(.Bez_T)
    a, b, c, d, e := bezier_levels(p0, p1, p2, p3, t)
    push_line_2d(v2(a), v2(b), t2(2), C_Z)
    push_line_2d(v2(b), v2(c), t2(2), C_Z)
    push_line_2d(v2(d), v2(e), t2(2), C_RESULT)
    push_circle_2d(v2(a), t2(3), C_Z)
    push_circle_2d(v2(b), t2(3), C_Z)
    push_circle_2d(v2(c), t2(3), C_Z)
    push_circle_2d(v2(d), t2(3), C_RESULT)
    push_circle_2d(v2(e), t2(3), C_RESULT)
    push_circle_2d(v2(math.lerp(d, e, t)), t2(6), C_ACCENT)
}

// What atan(y/x) alone would report for p: loses the quadrant that atan2 keeps.
naive_atan :: proc(p: rl.Vector2) -> f32 {
    return p.x != 0 ? math.atan(p.y / p.x) : (p.y >= 0 ? f32(math.PI) * 0.5 : f32(math.PI) * -0.5)
}

scene_atan2_2d :: proc() {
    p   := param_v2(.Atan2_X)
    ang := math.atan2(p.y, p.x)
    pc  := rl.Vector2{p.x, -p.y}

    push_line_2d(pc, {pc.x, 0}, t2(1), fade(C_X, 120))
    push_line_2d(pc, {0, pc.y}, t2(1), fade(C_Y, 120))
    push_arrow_2d({0, 0}, pc, C_ACCENT, t2(3))
    push_arc_2d({0, 0}, 0.6, 0, ang, t2(3), C_ACCENT)
    push_circle_2d(pc, t2(5), C_ACCENT)

    naive := naive_atan(p)
    if abs(naive - ang) > 1e-3 {
        ghost := rl.Vector2{math.cos(naive), -math.sin(naive)} * linalg.length(pc)
        push_line_2d({0, 0}, ghost, t2(2), C_DIM)
        push_arc_2d({0, 0}, 0.45, 0, naive, t2(2), C_DIM)
    }
}

push_spring_2d :: proc(a, b: rl.Vector2, coils: int, width, thick: f32, color: rl.Color) {
    dir := b - a
    L := linalg.length(dir)
    if L < 1e-4 {
        push_line_2d(a, b, thick, color)
        return
    }
    n    := dir / L
    perp := rl.Vector2{-n.y, n.x}
    segs := coils * 2
    prev := a
    for i in 1 ..< segs {
        f    := f32(i) / f32(segs)
        sign := f32(i % 2) * 2 - 1
        p    := a + n * (L * f) + perp * width * sign
        push_line_2d(prev, p, thick, color)
        prev = p
    }
    push_line_2d(prev, b, thick, color)
}

scene_gerstner_2d :: proc() {
    t       := param(.Wave_T)
    ang     := math.to_radians(param(.Wave_Dir))
    dx, dz  := math.cos(ang), math.sin(ang)
    amp_ref := max(param(.Wave_Amp), 1e-3)
    waves, count := gerstner_waves()

    push_line_2d({-GERSTNER_EXTENT, 0}, {GERSTNER_EXTENT, 0}, t2(2), fade(C_DIM, 160))

    STEPS :: 220
    prev: rl.Vector2
    for i in 0 ..= STEPS {
        s     := (f32(i) / f32(STEPS) * 2 - 1) * GERSTNER_EXTENT
        p     := gerstner_point(waves[:count], s * dx, s * dz, t)
        along := p.x * dx + p.z * dz
        pt    := rl.Vector2{along, -p.y}
        if i % 8 == 0 do push_line_2d({along, 0}, pt, t2(1), fade(C_Z, 60))
        if i > 0 do push_line_2d(prev, pt, t2(3), height_color(p.y, amp_ref))
        prev = pt
    }
}

scene_spring_2d :: proc() {
    target := param(.Spring_Target)
    x      := sim.spring_x
    anchor := rl.Vector2{-3.6, 0}

    push_line_2d({-3.6, 0}, {3.6, 0}, t2(1), fade(C_DIM, 120))
    push_line_2d({target, -0.5}, {target, 0.5}, t2(2), C_RESULT)
    push_circle_2d({target, 0}, t2(5), C_RESULT)

    push_spring_2d(anchor, {x, 0}, 10, 0.16, t2(2), C_DIM)
    push_circle_2d({x, 0}, t2(9), C_ACCENT)

    BASE  :: f32(1.9)
    SCALE :: f32(0.32)
    gx0, gx1 := f32(-3.6), f32(3.6)
    push_line_2d({gx0, BASE}, {gx1, BASE}, t2(1), fade(C_DIM, 120))
    push_line_2d({gx0, BASE - target * SCALE}, {gx1, BASE - target * SCALE}, t2(1), fade(C_RESULT, 120))

    n := sim.trail_count
    if n > 1 {
        prev: rl.Vector2
        for i in 0 ..< n {
            f  := f32(i) / f32(n - 1)
            v  := spring_trail_at(i)
            pt := rl.Vector2{gx0 + (gx1 - gx0) * f, BASE - v * SCALE}
            if i > 0 do push_line_2d(prev, pt, t2(2), C_Z)
            prev = pt
        }
    }
}

boid2 :: proc(p: rl.Vector3) -> rl.Vector2 { return {p.x, -p.z} }

push_boid_2d :: proc(pos, vel: rl.Vector2, size: f32, color: rl.Color) {
    h := linalg.normalize0(vel)
    if linalg.length(h) < 0.5 do h = {1, 0}
    perp := rl.Vector2{-h.y, h.x}
    tip  := pos + h * size
    a    := pos - h * size * 0.5 + perp * size * 0.5
    b    := pos - h * size * 0.5 - perp * size * 0.5
    push_tri_2d(tip, a, b, color)
}

scene_boids_2d :: proc() {
    count  := min(int(param(.Boid_Count)), MAX_BOIDS)
    vision := param(.Boid_Vision)
    B := BOID_BOUND

    corners := [4]rl.Vector2{{-B, -B}, {B, -B}, {B, B}, {-B, B}}
    for i in 0 ..< 4 do push_line_2d(corners[i], corners[(i + 1) % 4], t2(2), fade(C_DIM, 150))

    p0 := boid2(sim.boid_pos[0])
    push_circle_2d(p0, vision, fade(C_ACCENT, 28))
    push_arc_2d(p0, vision, 0, math.TAU, t2(2), fade(C_ACCENT, 170))

    for i in 0 ..< count {
        push_boid_2d(boid2(sim.boid_pos[i]), boid2(sim.boid_vel[i]), i == 0 ? 0.3 : 0.2, i == 0 ? C_ACCENT : C_Z)
    }
    push_circle_2d(p0, t2(4), C_ACCENT)

    if sim.boid0_n > 0 {
        steers := [3]struct{ v: rl.Vector3, c: rl.Color }{
            {sim.boid0_sep, C_X}, {sim.boid0_ali, C_Y}, {sim.boid0_coh, C_RESULT},
        }
        for s in steers do push_arrow_2d(p0, p0 + linalg.normalize0(boid2(s.v)) * 0.8, s.c, t2(2))
    }
}

scene_ease_2d :: proc() {
    T    := param(.Ease_T)
    pick := ease_pick()
    x0, x1 := f32(-3), f32(3)
    W := x1 - x0

    for ki in 0 ..< len(Ease_Kind) {
        k      := Ease_Kind(ki)
        yc     := (f32(ki) - 2.5) * 0.95
        bright := k == pick
        lw     := bright ? f32(3) : f32(1)
        rail_col  := fade(C_DIM, bright ? 200 : 80)
        curve_col := bright ? C_ACCENT : fade(C_Z, 120)
        obj_col   := bright ? C_RESULT : fade(C_Z, 160)

        push_line_2d({x0, yc}, {x1, yc}, t2(1), rail_col)

        STEPS :: 64
        prev: rl.Vector2
        for s in 0 ..= STEPS {
            t  := f32(s) / f32(STEPS)
            pt := rl.Vector2{x0 + W * t, yc - ease_at(k, t) * 0.42}
            if s > 0 do push_line_2d(prev, pt, t2(lw), curve_col)
            prev = pt
        }

        eT := ease_at(k, T)
        push_circle_2d({x0 + W * eT, yc}, t2(bright ? 7 : 5), obj_col)
        push_circle_2d({x0 + W * T, yc - eT * 0.42}, t2(3), curve_col)
    }
}
