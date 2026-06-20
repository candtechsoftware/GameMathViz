package main

import "core:c"
import "core:fmt"
import "core:math"
import "core:math/linalg"
import "base:runtime"
import clay "../clay-odin"
import rl "vendor:raylib"

BASE_UI_SCALE :: f32(1.5)
FONT_ID   :: u16(0)
FONT_PATH :: "assets/JetBrainsMono-Regular.ttf"
WIN_W     :: 1920
WIN_H     :: 1080

ui_scale: f32 = BASE_UI_SCALE

panel_w  :: proc "contextless" () -> f32 { return px(300) }
handle_w :: proc "contextless" () -> f32 { return px(10) }

px :: proc "contextless" (n: f32) -> f32 { return n * ui_scale }
fs :: proc "contextless" (n: f32) -> u16 { return u16(n * ui_scale) }
pu :: fs

txt :: proc(size: f32, color: clay.Color, lh: f32 = 0) -> ^clay.TextElementConfig {
    return clay.TextConfig({fontId = FONT_ID, fontSize = fs(size), textColor = color, lineHeight = u16(lh * ui_scale)})
}

set_dpi :: proc(dpr: f32) {
    new_scale := BASE_UI_SCALE * max(dpr, 1)
    if new_scale == ui_scale do return
    ratio := new_scale / ui_scale
    ui_scale = new_scale
    app.panel.width *= ratio
    if len(raylib_fonts) > 0 {
        rl.UnloadFont(app.font)
        app.font = rl.LoadFontEx(FONT_PATH, i32(px(48)), nil, 0)
        if app.font.texture.id == 0 do app.font = rl.GetFontDefault()
        rl.SetTextureFilter(app.font.texture, .BILINEAR)
        raylib_fonts[FONT_ID].font = app.font
    }
}

C_BG     :: rl.Color{10, 14, 20, 255}
C_GRID   :: rl.Color{34, 48, 68, 255}
C_X      :: rl.Color{255, 90, 110, 255}   // red
C_Y      :: rl.Color{90, 255, 160, 255}   // green
C_Z      :: rl.Color{90, 160, 255, 255}   // blue
C_ACCENT :: rl.Color{255, 204, 77, 255}   // yellow
C_RESULT :: rl.Color{201, 122, 255, 255}  // purple
C_DIM    :: rl.Color{120, 132, 150, 255}
C_KNOB   :: rl.Color{34, 45, 61, 255}     

UI_BG     :: clay.Color{17, 22, 31, 255}
UI_BG2    :: clay.Color{22, 29, 40, 255}
UI_TRACK  :: clay.Color{31, 41, 55, 255}
UI_HOVER  :: clay.Color{45, 58, 77, 255}
UI_PRESS  :: clay.Color{66, 86, 114, 255}
UI_TXT    :: clay.Color{230, 237, 243, 255}
UI_BODY   :: clay.Color{174, 185, 199, 255}
UI_DIM    :: clay.Color{107, 119, 133, 255}
UI_ACCENT :: clay.Color{255, 204, 77, 255}

cc :: proc "contextless" (col: rl.Color) -> clay.Color {
    return {f32(col.r), f32(col.g), f32(col.b), f32(col.a)}
}

fade :: proc "contextless" (col: rl.Color, a: u8) -> rl.Color {
    return {col.r, col.g, col.b, a}
}

Panel :: struct {
    width: f32,
    dragging: bool,
}

panel_default :: proc() -> Panel {
    return Panel{
        width = panel_w(),
        dragging = false,
    }
}

App_State :: struct {
    mode:  Mode,
    tab:   Category,
    view:  View,
    panel: Panel,

    params:  [Param]f32,
    playing: bit_set[Param],

    cam2d_target: rl.Vector2,
    cam2d_zoom:   f32,
    orbit_az: f32,
    orbit_el: f32,
    orbit_r:  f32,
    cam3d_target: rl.Vector3,

    draw_cmds: [dynamic]Draw_Cmd,

    font: rl.Font,
    mouse: rl.Vector2,
    mouse_down: bool,
    hover_button: bool,
    ui_rebuild: bool,
    active: Maybe(Param),   
}

app: App_State

init :: proc() {
    app = App_State{
        mode    = .Dot,
        tab     = .Math,
        view    = .D3,
        panel   = panel_default(),
        params  = PARAM_DEFAULTS,
        orbit_az = 0.7, orbit_el = 0.5, orbit_r = 9,
    }
    for info in MODE_INFO do if info.anim.autoplay do app.playing += {info.anim.param}
    home_2d_camera()
}

home_2d_camera :: proc() {
    app.cam2d_target = MODE_INFO[app.mode].home_2d
    app.cam2d_zoom   = px(55)
}

enter_mode :: proc(m: Mode) {
    app.mode = m
    recenter_view()
    if r := MODE_INFO[m].reset; r != nil do r()
}

recenter_view :: proc() {
    home_2d_camera()
    app.cam3d_target = {}
}

first_mode_in_tab :: proc(cat: Category) -> Mode {
    for m in Mode do if MODE_INFO[m].category == cat do return m
    return .Dot
}

set_log_level :: proc() {
    when ODIN_ARCH == .wasm32 || ODIN_ARCH == .wasm64p32 {
        rl.SetTraceLogLevel(.NONE)
    } else when ODIN_OPTIMIZATION_MODE == .Speed {
        rl.SetTraceLogLevel(.WARNING)
    } else {
        rl.SetTraceLogLevel(.INFO)
    }
}

setup :: proc() {
    set_log_level()
    rl.SetConfigFlags({.MSAA_4X_HINT, .WINDOW_RESIZABLE})
    rl.InitWindow(WIN_W, WIN_H, "GameMathViz")

    when ODIN_OS == .Darwin {
        // @TODO: force the viewport to recompute up front, by resizing smaller than larger 
        // this was needed on mac for accurate hit testing on for clay on first size render 
        // probably a better fix out there but don't want to spend alot of time on it now? 
        rl.SetWindowSize(WIN_W / 2, WIN_H / 2)
        rl.SetWindowSize(WIN_W, WIN_H)
    }

    init()
    clay_setup()
}

main :: proc() {
    when ODIN_ARCH == .wasm32 || ODIN_ARCH == .wasm64p32 {
        return
    } else {
        setup()
        defer rl.CloseWindow()
        rl.SetTargetFPS(240)
        for !rl.WindowShouldClose() {
            update()
        }
    }
}

clay_error :: proc "c" (err: clay.ErrorData) {
    context = runtime.default_context()
    when ODIN_ARCH != .wasm32 && ODIN_ARCH != .wasm64p32 {
        fmt.eprintfln("CLAY ERROR: %s", string(err.errorText.chars[:err.errorText.length]))
    }
}

clay_setup :: proc() {
    min_mem := clay.MinMemorySize()
    memory  := make([]u8, min_mem)
    arena   := clay.CreateArenaWithCapacityAndMemory(c.size_t(min_mem), raw_data(memory))
    clay.Initialize(
        arena,
        {f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())},
        {handler = clay_error},
    )
    clay.SetMeasureTextFunction(measure_text, nil)

    app.font = rl.LoadFontEx(FONT_PATH, i32(px(48)), nil, 0)
    if app.font.texture.id == 0 do app.font = rl.GetFontDefault()
    rl.SetTextureFilter(app.font.texture, .BILINEAR)
    append(&raylib_fonts, Raylib_Font{fontId = FONT_ID, font = app.font})
}

update :: proc() {
    free_all(context.temp_allocator)
    clear(&app.draw_cmds)

    app.mouse = rl.GetMousePosition()
    over_panel := app.mouse.x <= app.panel.width + handle_w()

    clay.SetLayoutDimensions({f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())})
    clay.SetPointerState({app.mouse.x, app.mouse.y}, rl.IsMouseButtonDown(.LEFT))

    clay.UpdateScrollContainers(true, {0, rl.GetMouseWheelMove() * 5}, rl.GetFrameTime())

    app.mouse_down = rl.IsMouseButtonDown(.LEFT)
    if rl.IsKeyPressed(.R) do recenter_view()

    panel_update()
    animate(rl.GetFrameTime())
    if upd := MODE_INFO[app.mode].update; upd != nil {
        upd(min(rl.GetFrameTime(), 1.0 / 30))
    }
    app.hover_button = false

    prev_mode, prev_view := app.mode, app.view
    prev_playing := app.playing
    commands := build_panel()
    if app.mode != prev_mode || app.view != prev_view || app.playing != prev_playing {
        app.ui_rebuild = true
        commands = build_panel()
        app.ui_rebuild = false
    }

    resize_id := clay.GetElementId(clay.MakeString("resize_handle"))
    if clay.PointerOver(resize_id) || app.panel.dragging {
        rl.SetMouseCursor(.RESIZE_EW)
    } else if app.hover_button {
        rl.SetMouseCursor(.POINTING_HAND)
    } else {
        rl.SetMouseCursor(.DEFAULT)
    }

    rl.BeginDrawing()
    defer rl.EndDrawing()
    rl.ClearBackground(C_BG)

    if app.view == .D2 do render_2d(over_panel)
    else               do render_3d(over_panel)

    clay_raylib_render(&commands)
    if app.mode == .Quaternion && app.view == .D3 {
        box := clay.GetElementData(clay.ID("circle")).boundingBox
        if box.width > 1 {
            rl.BeginScissorMode(0, 0, i32(app.panel.width), i32(rl.GetScreenHeight()))
            draw_unit_circle(box)
            rl.EndScissorMode()
        }
    }
    draw_topbar()
}

animate :: proc(dt: f32) {
    spec := MODE_INFO[app.mode].anim
    if spec.rate == 0 || spec.param not_in app.playing do return
    v := app.params[spec.param] + spec.rate * dt
    if spec.wrap > 0 do v = math.mod(v, spec.wrap)
    app.params[spec.param] = v
}

render_2d :: proc(over_panel: bool) {
    handle_pan_2d(over_panel)
    cam := rl.Camera2D{
        offset = {app.panel.width + (f32(rl.GetScreenWidth()) - app.panel.width) * 0.5, f32(rl.GetScreenHeight()) * 0.5},
        target = app.cam2d_target,
        zoom   = app.cam2d_zoom,
    }

    scene_grid_2d(cam)
    MODE_INFO[app.mode].scene_2d()

    rl.BeginMode2D(cam)
    draw_list_execute()
    rl.EndMode2D()
}

render_3d :: proc(over_panel: bool) {
    handle_orbit(over_panel)
    cam := rl.Camera3D{
        position   = orbit_position(),
        target     = app.cam3d_target,
        up         = {0, 1, 0},
        fovy       = 45,
        projection = .PERSPECTIVE,
    }

    scene_axes_3d()
    MODE_INFO[app.mode].scene_3d()

    rl.BeginMode3D(cam)
    rl.DrawGrid(20, 0.5)
    draw_list_execute()
    rl.EndMode3D()
}

panel_update :: proc() {
    panel := &app.panel
    hovered := app.mouse.x >= panel.width - 4 && app.mouse.x <= panel.width + handle_w() + 4

    if hovered && rl.IsMouseButtonPressed(.LEFT) do panel.dragging = true
    if !app.mouse_down do panel.dragging = false
    if panel.dragging do panel.width = clamp(app.mouse.x, px(67), 1.5 * panel_w())
}

orbit_position :: proc() -> rl.Vector3 {
    return app.cam3d_target + {
        app.orbit_r * math.cos(app.orbit_el) * math.sin(app.orbit_az),
        app.orbit_r * math.sin(app.orbit_el),
        app.orbit_r * math.cos(app.orbit_el) * math.cos(app.orbit_az),
    }
}

handle_orbit :: proc(over_panel: bool) {
    if !over_panel && app.active == nil && !app.panel.dragging {
        if app.mouse_down {
            d := rl.GetMouseDelta()
            if rl.IsKeyDown(.LEFT_CONTROL) || rl.IsKeyDown(.RIGHT_CONTROL) {
                pos   := orbit_position()
                fwd   := linalg.normalize0(app.cam3d_target - pos)
                right := linalg.normalize0(linalg.cross(fwd, rl.Vector3{0, 1, 0}))
                up    := linalg.cross(right, fwd)
                k     := app.orbit_r * 0.0015
                app.cam3d_target += (up * d.y - right * d.x) * k
            } else {
                app.orbit_az -= d.x * 0.006
                app.orbit_el  = clamp(app.orbit_el + d.y * 0.006, -1.4, 1.4)
            }
        }
        app.orbit_r = clamp(app.orbit_r - rl.GetMouseWheelMove() * 0.6, 3, 25)
    }
}

handle_pan_2d :: proc(over_panel: bool) {
    if !over_panel && app.active == nil && !app.panel.dragging {
        if app.mouse_down {
            d := rl.GetMouseDelta()
            app.cam2d_target -= d / app.cam2d_zoom
        }
        app.cam2d_zoom = clamp(app.cam2d_zoom * (1 + rl.GetMouseWheelMove() * 0.1), px(15), px(250))
    }
}
