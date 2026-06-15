package main

import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

HELIX_S :: f32(0.35)
BEZ_P0  :: rl.Vector3{-2, 0, 0}
BEZ_P3  :: rl.Vector3{2, 0, 0}

scene_axes_3d :: proc() {
    push_arrow_3d({0, 0, 0}, {1.2, 0, 0}, C_GRID)
    push_arrow_3d({0, 0, 0}, {0, 1.2, 0}, C_GRID)
    push_arrow_3d({0, 0, 0}, {0, 0, 1.2}, C_GRID)
}

scene_dot_3d :: proc() {
    a, b := param_v3(.A_X), param_v3(.B_X)
    push_arrow_3d({0, 0, 0}, a, C_X)
    push_arrow_3d({0, 0, 0}, b, C_Z)
    b_dir := linalg.normalize0(b)
    proj  := b_dir * linalg.dot(a, b_dir)
    push_line_3d(a, proj, C_ACCENT)
    push_arrow_3d({0, 0, 0}, proj, C_ACCENT, 0.02)
    push_sphere_3d(proj, 0.06, C_ACCENT)
}

scene_cross_3d :: proc() {
    a, b := param_v3(.A_X), param_v3(.B_X)
    push_arrow_3d({0, 0, 0}, a, C_X)
    push_arrow_3d({0, 0, 0}, b, C_Z)
    cr := linalg.cross(a, b)
    if linalg.length(cr) > 1e-3 do push_arrow_3d({0, 0, 0}, cr, C_RESULT)
    sum := a + b
    push_line_3d(a, sum, C_DIM)
    push_line_3d(b, sum, C_DIM)
}

scene_hadamard_3d :: proc() {
    a, b := param_v3(.A_X), param_v3(.B_X)
    c := a * b                              

    push_arrow_3d({0, 0, 0}, a, C_X)
    push_arrow_3d({0, 0, 0}, b, C_Z)
    push_arrow_3d({0, 0, 0}, c, C_RESULT)

    axes := [3]rl.Vector3{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}
    for ax, i in axes {
        if abs(a[i]) > 1e-3 do push_sphere_3d(ax * a[i], 0.05, C_X)       
        if abs(b[i]) > 1e-3 do push_sphere_3d(ax * b[i], 0.05, C_Z)       
        if abs(c[i]) > 1e-3 {
            push_sphere_3d(ax * c[i], 0.06, C_RESULT)                     
            push_line_3d(c, ax * c[i], fade(C_DIM, 120))                  
        }
    }
}

scene_normalize_3d :: proc() {
    a := param_v3(.A_X)
    n := linalg.normalize0(a)
    push_arrow_3d({0, 0, 0}, a, C_X)
    push_arrow_3d({0, 0, 0}, n, C_ACCENT)
    push_sphere_3d({0, 0, 0}, 1, fade(C_ACCENT, 40), wires = true)
    push_sphere_3d(n, 0.06, C_ACCENT)
}

scene_quaternion_3d :: proc() {
    axis := linalg.normalize0(param_v3(.Q_Axis_X))
    if linalg.length(axis) < 1e-3 do axis = {0, 1, 0}
    angle := math.to_radians(param(.Q_Angle))
    a := param_v3(.A_X)

    push_arrow_3d({0, 0, 0}, axis * 1.6, C_DIM)
    push_arrow_3d({0, 0, 0}, a, C_X)
    rotated := rl.Vector3RotateByQuaternion(a, rl.QuaternionFromAxisAngle(axis, angle))
    push_arrow_3d({0, 0, 0}, rotated, C_RESULT)

    prev := a
    STEPS :: 36
    for i in 1 ..= STEPS {
        q := rl.QuaternionFromAxisAngle(axis, angle * f32(i) / f32(STEPS))
        p := rl.Vector3RotateByQuaternion(a, q)
        push_line_3d(prev, p, C_ACCENT)
        prev = p
    }
}

scene_frustum_3d :: proc() {
    t  := math.tan(math.to_radians(param(.Fov)) * 0.5)
    np := frustum_plane(param(.Near), t)
    fp := frustum_plane(param(.Far), t)
    for i in 0 ..< 4 {
        j := (i + 1) % 4
        push_line_3d(np[i], np[j], C_Y)
        push_line_3d(fp[i], fp[j], C_Y)
        push_line_3d(np[i], fp[i], C_Y)
    }
    push_sphere_3d({0, 0, 0}, 0.1, C_ACCENT)
    push_arrow_3d({0, 0, 0}, {0, 0, -param(.Far)}, C_Z, 0.02)
    mid := -(param(.Near) + param(.Far)) * 0.5
    push_cube_3d({0, 0, mid}, {0.6, 0.6, 0.6}, C_X)
}

frustum_plane :: proc(dist, t: f32) -> [4]rl.Vector3 {
    hh := t * dist
    hw := hh * param(.Aspect)
    return { {-hw, -hh, -dist}, {hw, -hh, -dist}, {hw, hh, -dist}, {-hw, hh, -dist} }
}

scene_camera_3d :: proc() {
    yaw, pitch := math.to_radians(param(.Cam_Yaw)), math.to_radians(param(.Cam_Pitch))
    eye := rl.Vector3{math.cos(pitch) * math.sin(yaw), math.sin(pitch), math.cos(pitch) * math.cos(yaw)} * param(.Cam_Dist)
    target := rl.Vector3{}

    push_sphere_3d(target, 0.18, C_KNOB)
    push_sphere_3d(target, 0.08, C_ACCENT)
    push_line_3d(eye, target, C_DIM)

    fwd   := linalg.normalize0(target - eye)
    right := linalg.normalize0(linalg.cross(fwd, rl.Vector3{0, 1, 0}))
    up    := linalg.normalize0(linalg.cross(right, fwd))

    push_arrow_3d(eye, eye + right, C_X)
    push_arrow_3d(eye, eye + fwd,   C_Z)
    push_arrow_3d(eye, eye + up,    C_ACCENT)
}

scene_lerp_3d :: proc() {
    a, b := param_v3(.A_X), param_v3(.B_X)
    t := param(.Lerp_T)

    push_arrow_3d({}, a, C_X)
    push_arrow_3d({}, b, C_Z)
    push_line_3d(a, b, C_DIM)

    p := math.lerp(a, b, t)
    push_sphere_3d(p, 0.08, C_ACCENT)
    push_line_3d(a, p, C_ACCENT)
}

bezier_levels :: proc(p0, p1, p2, p3: rl.Vector3, t: f32) -> (a, b, c, d, e: rl.Vector3) {
    a = math.lerp(p0, p1, t)
    b = math.lerp(p1, p2, t)
    c = math.lerp(p2, p3, t)
    d = math.lerp(a, b, t)
    e = math.lerp(b, c, t)
    return
}

bezier_point :: proc(p0, p1, p2, p3: rl.Vector3, t: f32) -> rl.Vector3 {
    _, _, _, d, e := bezier_levels(p0, p1, p2, p3, t)
    return math.lerp(d, e, t)
}

scene_sincos_3d :: proc() {
    ang := math.to_radians(param(.Trig_Angle))
    sn, cs := math.sin(ang), math.cos(ang)

    push_arc_3d({0, 0, 0}, {0, 0, 1}, {0, 1, 0}, 0, math.TAU, C_CIRCLE, 64)
    cp := rl.Vector3{0, sn, cs}
    push_line_3d({0, 0, 0}, cp, C_ACCENT)
    push_sphere_3d(cp, 0.05, C_ACCENT)

    HSTEPS :: 256
    ph, ps, pc: rl.Vector3
    for i in 0 ..= HSTEPS {
        a := GRAPH_SPAN * f32(i) / HSTEPS
        as, ac := math.sin(a), math.cos(a)
        h := rl.Vector3{a * HELIX_S, as, ac}
        s := rl.Vector3{a * HELIX_S, as, 0}
        c := rl.Vector3{a * HELIX_S, 0, ac}
        if i > 0 {
            push_line_3d(ph, h, C_ACCENT)
            push_line_3d(ps, s, C_Y)
            push_line_3d(pc, c, C_X)
        }
        ph, ps, pc = h, s, c
    }
    hx := ang * HELIX_S
    hcur := rl.Vector3{hx, sn, cs}
    scur := rl.Vector3{hx, sn, 0}
    ccur := rl.Vector3{hx, 0, cs}
    push_line_3d(hcur, scur, C_DIM)
    push_line_3d(hcur, ccur, C_DIM)
    push_line_3d(cp, hcur, C_DIM)
    push_sphere_3d(hcur, 0.06, C_ACCENT)
    push_sphere_3d(scur, 0.05, C_Y)
    push_sphere_3d(ccur, 0.05, C_X)
}

scene_atan2_3d :: proc() {
    v    := param_v3(.A_X)
    flat := rl.Vector3{v.x, 0, v.z}
    yaw  := math.atan2(v.x, v.z)

    push_arrow_3d({0, 0, 0}, {0, 0, 1.4}, C_Z)
    push_arrow_3d({0, 0, 0}, v, C_ACCENT)
    if linalg.length(flat) > 1e-3 do push_arrow_3d({0, 0, 0}, flat, C_RESULT)
    push_line_3d(v, flat, C_DIM)

    push_arc_3d({0, 0, 0}, {0, 0, 0.8}, {0.8, 0, 0}, 0, yaw, C_ACCENT)
}

scene_tan_3d :: proc() {
    center := rl.Vector3{-2.5, 0, 0}
    ang := math.to_radians(param(.Trig_Angle))
    s, c := math.sin(ang), math.cos(ang)
    tan_x := center.x + 1

    push_arc_3d(center, {1, 0, 0}, {0, 1, 0}, 0, math.TAU, C_CIRCLE, 64)
    push_line_3d({tan_x, -2.2, 0}, {tan_x, 2.2, 0}, C_DIM)
    p := center + rl.Vector3{c, s, 0}
    push_line_3d(center, p, C_ACCENT)
    push_sphere_3d(p, 0.045, C_ACCENT)
    if abs(c) > 1e-3 && abs(s / c) < 6 {
        tp := rl.Vector3{tan_x, s / c, 0}
        push_line_3d(center, tp, fade(C_DIM, 150))
        push_line_3d({tan_x, 0, 0}, tp, C_RESULT)
        push_sphere_3d(tp, 0.05, C_RESULT)
    }

    STEPS :: 256
    prev: rl.Vector3
    prev_ok := false
    for i in 0 ..= STEPS {
        a  := GRAPH_SPAN * f32(i) / STEPS
        cv := math.cos(a)
        tv := math.sin(a) / cv
        if abs(cv) < 0.02 || abs(tv) > 4 {
            prev_ok = false
            continue
        }
        pt := rl.Vector3{a * X_SCALE, tv, 0}
        if prev_ok do push_line_3d(prev, pt, C_RESULT)
        prev = pt
        prev_ok = true
    }
    for k in 0 ..< 4 {
        ax := (math.PI * 0.5 + f32(k) * math.PI) * X_SCALE
        push_line_3d({ax, -4, 0}, {ax, 4, 0}, fade(C_DIM, 90))
    }
    if abs(c) > 1e-3 && abs(s / c) < 4 {
        push_sphere_3d({ang * X_SCALE, s / c, 0}, 0.05, C_RESULT)
    }
}

scene_inverse_3d :: proc() {
    v  := param(.Inv_Value)
    a1 := math.asin(v)
    a2 := math.acos(v)

    push_arc_3d({0, 0, 0}, {1, 0, 0}, {0, 1, 0}, 0, math.TAU, C_CIRCLE, 64)
    push_arc_3d({0, 0, 0}, {0.96, 0, 0}, {0, 0.96, 0}, -math.PI * 0.5, math.PI * 0.5, fade(C_ACCENT, 140))
    push_arc_3d({0, 0, 0}, {1.04, 0, 0}, {0, 1.04, 0}, 0, math.PI, fade(C_RESULT, 140))

    push_line_3d({-1.6, v, 0}, {1.6, v, 0}, C_Y)
    push_line_3d({v, -1.6, 0}, {v, 1.6, 0}, C_X)
    p1 := rl.Vector3{math.cos(a1), v, 0}
    p2 := rl.Vector3{v, math.sin(a2), 0}
    push_line_3d({0, 0, 0}, p1, C_ACCENT)
    push_line_3d({0, 0, 0}, p2, C_RESULT)
    push_arc_3d({0, 0, 0}, {0.35, 0, 0}, {0, 0.35, 0}, 0, a1, C_ACCENT)
    push_arc_3d({0, 0, 0}, {0.5, 0, 0}, {0, 0.5, 0}, 0, a2, C_RESULT)
    push_sphere_3d(p1, 0.05, C_ACCENT)
    push_sphere_3d(p2, 0.05, C_RESULT)
}

scene_motion_3d :: proc() {
    t := param(.Motion_T) * param(.Motion_Freq)
    amp := param(.Motion_Amp)
    N :: 11
    for ix in 0 ..< N {
        for iz in 0 ..< N {
            x := (f32(ix) - f32(N - 1) * 0.5) * 0.5
            z := (f32(iz) - f32(N - 1) * 0.5) * 0.5
            phase := math.sin(t - math.sqrt(x * x + z * z) * 2)
            y := amp * 0.5 * phase
            push_cube_3d({x, y, z}, {0.18, 0.18, 0.18}, rl.ColorLerp(C_Z, C_ACCENT, (phase + 1) * 0.5))
        }
    }
}

scene_reflect_3d :: proc() {
    v := param_v3(.A_X)
    n := linalg.normalize0(param_v3(.B_X))
    if linalg.length(n) < 1e-3 do n = {0, 1, 0}
    r := linalg.reflect(v, n)

    axis  := linalg.cross(rl.Vector3{0, 0, 1}, n)
    angle := math.to_degrees(math.acos(clamp(linalg.dot(rl.Vector3{0, 0, 1}, n), -1, 1)))
    if linalg.length(axis) < 1e-4 do axis = {1, 0, 0}
    push_circle_3d({0, 0, 0}, 1.4, axis, angle, C_DIM)

    push_line_3d({0, 0, 0}, v, fade(C_DIM, 120))
    push_arrow_3d(-v, {0, 0, 0}, C_X)
    push_arrow_3d({0, 0, 0}, n * 1.2, C_Y)
    push_arrow_3d({0, 0, 0}, r, C_RESULT)
}

scene_bezier_3d :: proc() {
    p0, p1, p2, p3 := BEZ_P0, param_v3(.A_X), param_v3(.B_X), BEZ_P3

    push_line_3d(p0, p1, C_DIM)
    push_line_3d(p1, p2, C_DIM)
    push_line_3d(p2, p3, C_DIM)
    push_sphere_3d(p0, 0.06, C_DIM)
    push_sphere_3d(p3, 0.06, C_DIM)
    push_sphere_3d(p1, 0.06, C_X)
    push_sphere_3d(p2, 0.06, C_X)

    STEPS :: 96
    prev := p0
    for i in 1 ..= STEPS {
        p := bezier_point(p0, p1, p2, p3, f32(i) / STEPS)
        push_line_3d(prev, p, C_ACCENT)
        prev = p
    }

    t := param(.Bez_T)
    a, b, c, d, e := bezier_levels(p0, p1, p2, p3, t)
    push_line_3d(a, b, C_Z)
    push_line_3d(b, c, C_Z)
    push_line_3d(d, e, C_RESULT)
    push_sphere_3d(a, 0.04, C_Z)
    push_sphere_3d(b, 0.04, C_Z)
    push_sphere_3d(c, 0.04, C_Z)
    push_sphere_3d(d, 0.04, C_RESULT)
    push_sphere_3d(e, 0.04, C_RESULT)
    push_sphere_3d(math.lerp(d, e, t), 0.08, C_ACCENT)
}

GERSTNER_EXTENT :: f32(3.4)
GERSTNER_N      :: 44
GERSTNER_WAVES  :: 4

Gerstner_Wave :: struct {
    dx, dz, k, w, amp, qa: f32,
}

gerstner_waves :: proc() -> (waves: [GERSTNER_WAVES]Gerstner_Wave, count: int) {
    count = min(int(param(.Wave_Count)), GERSTNER_WAVES)
    base_dir := math.to_radians(param(.Wave_Dir))
    base_amp := param(.Wave_Amp)
    base_len := param(.Wave_Len)
    steep    := param(.Wave_Steep)
    for i in 0 ..< count {
        ang    := base_dir + f32(i) * 0.9
        lambda := base_len * math.pow(0.68, f32(i))
        k      := math.TAU / lambda
        waves[i] = {
            dx  = math.cos(ang),
            dz  = math.sin(ang),
            k   = k,
            w   = math.sqrt(GERSTNER_G * k),
            amp = base_amp * math.pow(0.62, f32(i)),
            qa  = steep / (k * f32(count)),
        }
    }
    return
}

gerstner_point :: proc(waves: []Gerstner_Wave, x, z, t: f32) -> rl.Vector3 {
    px, py, pz := x, f32(0), z
    for wv in waves {
        phase := wv.k * (wv.dx * x + wv.dz * z) - wv.w * t
        c, s  := math.cos(phase), math.sin(phase)
        px += wv.qa * wv.dx * c
        pz += wv.qa * wv.dz * c
        py += wv.amp * s
    }
    return {px, py, pz}
}

height_color :: proc(y, amp_ref: f32) -> rl.Color {
    return rl.ColorLerp(C_Z, C_ACCENT, clamp(y / amp_ref * 0.5 + 0.5, 0, 1))
}

scene_gerstner_3d :: proc() {
    t := param(.Wave_T)
    amp_ref := max(param(.Wave_Amp), 1e-3)
    waves, count := gerstner_waves()

    pts: [GERSTNER_N][GERSTNER_N]rl.Vector3
    for ix in 0 ..< GERSTNER_N {
        for iz in 0 ..< GERSTNER_N {
            x := (f32(ix) / f32(GERSTNER_N - 1) * 2 - 1) * GERSTNER_EXTENT
            z := (f32(iz) / f32(GERSTNER_N - 1) * 2 - 1) * GERSTNER_EXTENT
            pts[ix][iz] = gerstner_point(waves[:count], x, z, t)
        }
    }

    for ix in 0 ..< GERSTNER_N {
        for iz in 0 ..< GERSTNER_N {
            if ix + 1 < GERSTNER_N {
                push_line_3d(pts[ix][iz], pts[ix + 1][iz], height_color((pts[ix][iz].y + pts[ix + 1][iz].y) * 0.5, amp_ref))
            }
            if iz + 1 < GERSTNER_N {
                push_line_3d(pts[ix][iz], pts[ix][iz + 1], height_color((pts[ix][iz].y + pts[ix][iz + 1].y) * 0.5, amp_ref))
            }
        }
    }
}

push_helix_3d :: proc(a, b: rl.Vector3, coils: int, radius: f32, color: rl.Color) {
    axis := b - a
    L := linalg.length(axis)
    if L < 1e-4 {
        push_line_3d(a, b, color)
        return
    }
    n  := axis / L
    up := abs(n.y) < 0.9 ? rl.Vector3{0, 1, 0} : rl.Vector3{1, 0, 0}
    u  := linalg.normalize0(linalg.cross(n, up))
    v  := linalg.cross(n, u)

    STEPS :: 96
    turns := f32(coils)
    prev  := a
    for i in 1 ..= STEPS {
        f   := f32(i) / f32(STEPS)
        ang := f * turns * math.TAU
        p   := a + n * (L * f) + (u * math.cos(ang) + v * math.sin(ang)) * radius
        push_line_3d(prev, p, color)
        prev = p
    }
}

scene_spring_3d :: proc() {
    target := param(.Spring_Target)
    x      := sim.spring_x
    anchor := rl.Vector3{-3, 0, 0}

    push_cube_3d(anchor + {-0.1, 0, 0}, {0.2, 1.2, 1.2}, C_KNOB)
    push_circle_3d({target, 0, 0}, 0.28, {1, 0, 0}, 0, C_RESULT)
    push_sphere_3d({target, 0, 0}, 0.07, C_RESULT)
    push_helix_3d(anchor, {x, 0, 0}, 14, 0.22, C_DIM)
    push_sphere_3d({x, 0, 0}, 0.2, C_ACCENT)
}

draw_box_wire_3d :: proc(h: f32, color: rl.Color) {
    corners := [8]rl.Vector3{
        {-h, -h, -h}, {h, -h, -h}, {h, -h, h}, {-h, -h, h},
        {-h, h, -h}, {h, h, -h}, {h, h, h}, {-h, h, h},
    }
    edges := [12][2]int{
        {0, 1}, {1, 2}, {2, 3}, {3, 0},
        {4, 5}, {5, 6}, {6, 7}, {7, 4},
        {0, 4}, {1, 5}, {2, 6}, {3, 7},
    }
    for e in edges do push_line_3d(corners[e[0]], corners[e[1]], color)
}

BOID_LOD       :: i32(4)    
FOCUS_BOID_LOD :: i32(10)   

scene_boids_3d :: proc() {
    count  := min(int(param(.Boid_Count)), MAX_BOIDS)
    vision := param(.Boid_Vision)
    draw_box_wire_3d(BOID_BOUND, fade(C_DIM, 120))

    p0 := sim.boid_pos[0]
    push_sphere_3d(p0, vision, fade(C_ACCENT, 40), wires = true)

    for i in 0 ..< count {
        p := sim.boid_pos[i]
        h := linalg.normalize0(sim.boid_vel[i]) * 0.3
        col := i == 0 ? C_ACCENT : C_Z
        push_line_3d(p - h * 0.5, p + h, col)
        push_sphere_3d(p + h, i == 0 ? 0.07 : 0.04, col, lod = i == 0 ? FOCUS_BOID_LOD : BOID_LOD)
    }

    if sim.boid0_n > 0 {
        steers := [3]struct{ v: rl.Vector3, c: rl.Color }{
            {sim.boid0_sep, C_X}, {sim.boid0_ali, C_Y}, {sim.boid0_coh, C_RESULT},
        }
        for s in steers do push_arrow_3d(p0, p0 + linalg.normalize0(s.v) * 0.9, s.c)
    }
}

scene_ease_3d :: proc() {
    T    := param(.Ease_T)
    pick := ease_pick()
    x0, x1 := f32(-3), f32(3)
    W := x1 - x0

    for ki in 0 ..< len(Ease_Kind) {
        k      := Ease_Kind(ki)
        z      := (f32(ki) - 2.5) * 0.6
        bright := k == pick
        push_line_3d({x0, 0, z}, {x1, 0, z}, fade(C_DIM, bright ? 200 : 80))
        push_sphere_3d({x0 + W * ease_at(k, T), 0, z}, bright ? 0.16 : 0.1, bright ? C_RESULT : fade(C_Z, 160))
    }
}
