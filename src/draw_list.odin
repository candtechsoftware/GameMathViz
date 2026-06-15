package main

import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

Line3 :: struct {
    a, b:  rl.Vector3,
    color: rl.Color,
}

Arrow3 :: struct {
    from, to: rl.Vector3,
    color:    rl.Color,
    radius:   f32,
}

Sphere3 :: struct {
    center: rl.Vector3,
    radius: f32,
    color:  rl.Color,
    wires:  bool,
    lod:    i32,  
}

Cube3 :: struct {
    center, size: rl.Vector3,
    color:        rl.Color,
}

Arc3 :: struct {
    center, u, v: rl.Vector3,
    a0, a1:       f32,
    color:        rl.Color,
    steps:        i32,
}

Circle3 :: struct {
    center: rl.Vector3,
    radius: f32,
    axis:   rl.Vector3,
    angle:  f32,
    color:  rl.Color,
}

Line2 :: struct {
    a, b:  rl.Vector2,
    thick: f32,
    color: rl.Color,
}

Arrow2 :: struct {
    from, to: rl.Vector2,
    color:    rl.Color,
    thick:    f32,
}

Arc2 :: struct {
    center:                rl.Vector2,
    radius, a0, a1, thick: f32,
    color:                 rl.Color,
}

Circle2 :: struct {
    center: rl.Vector2,
    radius: f32,
    color:  rl.Color,
}

Tri2 :: struct {
    a, b, c: rl.Vector2,
    color:   rl.Color,
}

Rect2 :: struct {
    pos, size: rl.Vector2,
    color:     rl.Color,
}

Dashed_V2 :: struct {
    x, y0, y1, thick: f32,
    color:            rl.Color,
}

Draw_Cmd :: union {
    Line3,
    Arrow3,
    Sphere3,
    Cube3,
    Arc3,
    Circle3,
    Line2,
    Arrow2,
    Arc2,
    Circle2,
    Tri2,
    Rect2,
    Dashed_V2,
}

push_line_3d :: proc(a, b: rl.Vector3, color: rl.Color) {
    append(&app.draw_cmds, Line3{a, b, color})
}

push_arrow_3d :: proc(from, to: rl.Vector3, color: rl.Color, radius: f32 = 0.03) {
    append(&app.draw_cmds, Arrow3{from, to, color, radius})
}

push_sphere_3d :: proc(center: rl.Vector3, radius: f32, color: rl.Color, wires := false, lod: i32 = 0) {
    append(&app.draw_cmds, Sphere3{center, radius, color, wires, lod})
}

push_cube_3d :: proc(center, size: rl.Vector3, color: rl.Color) {
    append(&app.draw_cmds, Cube3{center, size, color})
}

push_arc_3d :: proc(center, u, v: rl.Vector3, a0, a1: f32, color: rl.Color, steps: i32 = 48) {
    append(&app.draw_cmds, Arc3{center, u, v, a0, a1, color, steps})
}

push_circle_3d :: proc(center: rl.Vector3, radius: f32, axis: rl.Vector3, angle: f32, color: rl.Color) {
    append(&app.draw_cmds, Circle3{center, radius, axis, angle, color})
}

push_line_2d :: proc(a, b: rl.Vector2, thick: f32, color: rl.Color) {
    append(&app.draw_cmds, Line2{a, b, thick, color})
}

push_arrow_2d :: proc(from, to: rl.Vector2, color: rl.Color, thick: f32) {
    append(&app.draw_cmds, Arrow2{from, to, color, thick})
}

push_arc_2d :: proc(center: rl.Vector2, radius, a0, a1, thick: f32, color: rl.Color) {
    append(&app.draw_cmds, Arc2{center, radius, a0, a1, thick, color})
}

push_circle_2d :: proc(center: rl.Vector2, radius: f32, color: rl.Color) {
    append(&app.draw_cmds, Circle2{center, radius, color})
}

push_tri_2d :: proc(a, b, c: rl.Vector2, color: rl.Color) {
    append(&app.draw_cmds, Tri2{a, b, c, color})
}

push_rect_2d :: proc(pos, size: rl.Vector2, color: rl.Color) {
    append(&app.draw_cmds, Rect2{pos, size, color})
}

push_dashed_v_2d :: proc(x, y0, y1, thick: f32, color: rl.Color) {
    append(&app.draw_cmds, Dashed_V2{x, y0, y1, thick, color})
}

draw_list_execute :: proc() {
    for cmd in app.draw_cmds {
        switch c in cmd {
        case Line3:
            rl.DrawLine3D(c.a, c.b, c.color)
        case Arrow3:
            exec_arrow_3d(c)
        case Sphere3:
            if c.wires       do rl.DrawSphereWires(c.center, c.radius, 12, 12, c.color)
            else if c.lod > 0 do rl.DrawSphereEx(c.center, c.radius, c.lod, c.lod, c.color)
            else             do rl.DrawSphere(c.center, c.radius, c.color)
        case Cube3:
            rl.DrawCubeV(c.center, c.size, c.color)
        case Arc3:
            exec_arc_3d(c)
        case Circle3:
            rl.DrawCircle3D(c.center, c.radius, c.axis, c.angle, c.color)
        case Line2:
            rl.DrawLineEx(c.a, c.b, c.thick, c.color)
        case Arrow2:
            exec_arrow_2d(c)
        case Arc2:
            exec_arc_2d(c)
        case Circle2:
            rl.DrawCircleV(c.center, c.radius, c.color)
        case Tri2:
            rl.DrawTriangle(c.a, c.b, c.c, c.color)
            rl.DrawTriangle(c.a, c.c, c.b, c.color)
        case Rect2:
            rl.DrawRectangleV(c.pos, c.size, c.color)
        case Dashed_V2:
            exec_dashed_v_2d(c)
        }
    }
}

exec_arrow_3d :: proc(c: Arrow3) {
    dir := c.to - c.from
    l := linalg.length(dir)
    if l < 1e-4 do return
    head := min(l * 0.22, 0.4)
    n := dir / l
    shaft_end := c.from + n * (l - head)
    rl.DrawCylinderEx(c.from, shaft_end, c.radius, c.radius, 12, c.color)
    rl.DrawCylinderEx(shaft_end, c.to, c.radius * 2.4, 0, 16, c.color)
}

exec_arc_3d :: proc(c: Arc3) {
    prev := c.center + c.u * math.cos(c.a0) + c.v * math.sin(c.a0)
    for i in 1 ..= c.steps {
        a := c.a0 + (c.a1 - c.a0) * f32(i) / f32(c.steps)
        p := c.center + c.u * math.cos(a) + c.v * math.sin(a)
        rl.DrawLine3D(prev, p, c.color)
        prev = p
    }
}

exec_arrow_2d :: proc(c: Arrow2) {
    dir := c.to - c.from
    l := linalg.length(dir)
    if l < 1e-4 do return
    head := min(l * 0.25, 0.18)
    n := dir / l
    rl.DrawLineEx(c.from, c.to - n * head, c.thick, c.color)
    rl.DrawPoly(c.to - n * head * 0.5, 3, head * 0.6, math.to_degrees(math.atan2(n.y, n.x)), c.color)
}

exec_arc_2d :: proc(c: Arc2) {
    STEPS :: 48
    prev := c.center + rl.Vector2{math.cos(c.a0), -math.sin(c.a0)} * c.radius
    for i in 1 ..= STEPS {
        a := c.a0 + (c.a1 - c.a0) * f32(i) / STEPS
        p := c.center + rl.Vector2{math.cos(a), -math.sin(a)} * c.radius
        rl.DrawLineEx(prev, p, c.thick, c.color)
        prev = p
    }
}

exec_dashed_v_2d :: proc(c: Dashed_V2) {
    seg :: f32(0.12)
    for y := c.y0; y < c.y1; y += seg * 2 {
        rl.DrawLineEx({c.x, y}, {c.x, min(y + seg, c.y1)}, c.thick, c.color)
    }
}
