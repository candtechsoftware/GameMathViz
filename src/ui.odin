package main

import "core:fmt"
import "core:math"
import clay "../clay-odin"
import rl "vendor:raylib"

build_panel :: proc() -> clay.ClayArray(clay.RenderCommand) {
    clay.BeginLayout()

    if clay.UI(clay.ID("Root"))({
        layout = {sizing = {width = clay.SizingGrow(), height = clay.SizingGrow()}},
    }) {
        if clay.UI(clay.ID("Panel"))({
            layout = {
                sizing          = {width = clay.SizingFixed(app.panel.width), height = clay.SizingGrow()},
                padding         = {pu(18), pu(18), pu(20), pu(24)},
                childGap        = pu(14),
                layoutDirection = .TopToBottom,
            },
            backgroundColor = UI_BG,
            clip            = {vertical = true, childOffset = clay.GetScrollOffset()},
        }) {
            clay.Text("Game Math Viz", txt(26, UI_TXT))
            clay.TextDynamic(app.view == .D2 ? "drag to pan, scroll to zoom" : "drag to orbit, scroll to zoom", txt(13, UI_DIM))

            view_toggle()
            tab_buttons()
            mode_buttons()
            section_label(MODE_INFO[app.mode].label)
            legend()
            sliders()
            readout()

            if app.mode == .Quaternion && app.view == .D3 {
                if clay.UI(clay.ID("circle"))({
                    layout = {sizing = {width = clay.SizingGrow(), height = clay.SizingFixed(px(150))}},
                    backgroundColor = UI_BG2,
                    cornerRadius    = clay.CornerRadiusAll(px(8)),
                }) {}
            }
        }

        if clay.UI(clay.ID("resize_handle"))({
            layout = {
                sizing = {width = clay.SizingFixed(handle_w()), height = clay.SizingGrow()},
            },
        }) {}

    }

    return clay.EndLayout()
}

button :: proc(id_str, label: string, active: bool) -> bool {
    id      := clay.ID(id_str)
    hovered := clay.PointerOver(id)
    pressed := hovered && app.mouse_down
    if hovered do app.hover_button = true

    bg, fg: clay.Color
    switch {
    case active && pressed: bg = clay.Color{222, 170, 45, 255}; fg = UI_BG
    case active:            bg = UI_ACCENT;                     fg = UI_BG
    case pressed:           bg = UI_PRESS;                      fg = UI_TXT
    case hovered:           bg = UI_HOVER;                      fg = UI_TXT
    case:                   bg = UI_TRACK;                      fg = UI_TXT
    }
    if clay.UI(id)({
        layout = {
            sizing         = {width = clay.SizingGrow(), height = clay.SizingFixed(px(32))},
            childAlignment = {x = .Center, y = .Center},
        },
        backgroundColor = bg,
        cornerRadius    = clay.CornerRadiusAll(px(6)),
    }) {
        clay.TextDynamic(label, txt(14, fg))
    }
    return hovered && rl.IsMouseButtonPressed(.LEFT) && !app.ui_rebuild
}

tab_buttons :: proc() {
    if clay.UI(clay.ID("tabrow"))({
        layout = {sizing = {width = clay.SizingGrow()}, childGap = pu(8), layoutDirection = .LeftToRight},
    }) {
        for cat in Category {
            name := CATEGORY_NAMES[cat]
            if button(name, name, app.tab == cat) && app.tab != cat {
                app.tab = cat
                enter_mode(first_mode_in_tab(cat))
            }
        }
    }
}

mode_buttons :: proc() {
    modes: [len(Mode)]Mode
    count := 0
    for m in Mode {
        if MODE_INFO[m].category == app.tab {
            modes[count] = m
            count += 1
        }
    }

    cols :: 2
    rows := (count + cols - 1) / cols
    for row in 0 ..< rows {
        if clay.UI(clay.ID_LOCAL("mrow", u32(row)))({
            layout = {sizing = {width = clay.SizingGrow()}, childGap = pu(8), layoutDirection = .LeftToRight},
        }) {
            for col in 0 ..< cols {
                i := row * cols + col
                if i >= count do break
                m := modes[i]
                if button(MODE_INFO[m].label, MODE_INFO[m].label, app.mode == m) && m != app.mode {
                    enter_mode(m)
                }
            }
        }
    }
}

view_toggle :: proc() {
    if clay.UI(clay.ID("viewrow"))({
        layout = {sizing = {width = clay.SizingGrow()}, childGap = pu(8), layoutDirection = .LeftToRight},
    }) {
        if button("2D", "2D", app.view == .D2) && app.view != .D2 {
            app.view = .D2
            home_2d_camera()
        }
        if button("3D", "3D", app.view == .D3) do app.view = .D3
    }
}

section_label :: proc(text: string) {
    if clay.UI()({layout = {sizing = {width = clay.SizingGrow()}, padding = {0, 0, pu(6), 0}}}) {
        clay.TextDynamic(text, txt(18, UI_ACCENT))
    }
}

legend :: proc() {
    if clay.UI()({layout = {sizing = {width = clay.SizingGrow()}, childGap = pu(6), layoutDirection = .TopToBottom}}) {
        for item in MODE_INFO[app.mode].legend {
            if app.view not_in item.views do continue
            if clay.UI()({
                layout = {sizing = {width = clay.SizingGrow()}, childGap = pu(8), childAlignment = {y = .Center}, layoutDirection = .LeftToRight},
            }) {
                if clay.UI()({
                    layout = {sizing = {width = clay.SizingFixed(px(12)), height = clay.SizingFixed(px(12))}},
                    backgroundColor = cc(item.color),
                    cornerRadius    = clay.CornerRadiusAll(px(3)),
                }) {}
                clay.TextDynamic(item.text, txt(13, UI_DIM))
            }
        }
    }
}

sliders :: proc() {
    info := MODE_INFO[app.mode]
    for s in info.sliders {
        if app.view in s.views do slider(s)
    }
    if info.anim.rate != 0 {
        playing := info.anim.param in app.playing
        if button("anim_play", playing ? info.anim.on : info.anim.off, playing) {
            if playing do app.playing -= {info.anim.param}
            else       do app.playing += {info.anim.param}
        }
    }
}

slider :: proc(s: Slider) {
    track_id := clay.ID(s.label)

    if !app.ui_rebuild {
        box := clay.GetElementData(track_id).boundingBox
        if rl.IsMouseButtonPressed(.LEFT) &&
           rl.CheckCollisionPointRec(app.mouse, {box.x, box.y, box.width, box.height}) {
            app.active = s.param
        }
        if active, ok := app.active.?; ok && active == s.param {
            if rl.IsMouseButtonReleased(.LEFT) do app.active = nil
            else if box.width > 0 {
                t := clamp((app.mouse.x - box.x) / box.width, 0, 1)
                app.params[s.param] = s.lo + t * (s.hi - s.lo)
            }
        }
    }

    value := app.params[s.param]
    fill  := clamp((value - s.lo) / (s.hi - s.lo), 0, 1)
    if clay.UI()({layout = {sizing = {width = clay.SizingGrow()}, childGap = pu(5), layoutDirection = .TopToBottom}}) {
        if clay.UI()({layout = {sizing = {width = clay.SizingGrow()}, layoutDirection = .LeftToRight}}) {
            clay.TextDynamic(s.label, txt(13, UI_BODY))
            if clay.UI()({layout = {sizing = {width = clay.SizingGrow()}}}) {}   
            clay.TextDynamic(fmt.tprintf("%.2f", value), txt(13, UI_TXT))
        }
        if clay.UI(track_id)({
            layout          = {sizing = {width = clay.SizingGrow(), height = clay.SizingFixed(px(10))}},
            backgroundColor = UI_TRACK,
            cornerRadius    = clay.CornerRadiusAll(px(5)),
        }) {
            if clay.UI()({
                layout          = {sizing = {width = clay.SizingPercent(fill), height = clay.SizingGrow()}},
                backgroundColor = cc(s.color),
                cornerRadius    = clay.CornerRadiusAll(px(5)),
            }) {}
        }
    }
}

readout :: proc() {
    head, sub := MODE_INFO[app.mode].readout()
    if clay.UI()({
        layout = {sizing = {width = clay.SizingGrow()}, padding = clay.PaddingAll(pu(12)), childGap = pu(5), layoutDirection = .TopToBottom},
        backgroundColor = UI_BG2,
        cornerRadius    = clay.CornerRadiusAll(px(8)),
    }) {
        clay.TextDynamic(head, txt(15, UI_ACCENT))
        clay.TextDynamic(sub,  txt(12, UI_DIM))
    }
}

draw_unit_circle :: proc(box: clay.BoundingBox) {
    cy := box.y + box.height * 0.5
    cx := box.x + box.height * 0.5
    r  := box.height * 0.5 - px(16)
    ang := math.to_radians(param(.Q_Angle))
    p   := rl.Vector2{cx + math.cos(ang) * r, cy - math.sin(ang) * r}

    rl.DrawLineV({box.x + px(6), cy}, {cx + r + px(10), cy}, C_GRID)
    rl.DrawLineV({cx, cy - r - px(10)}, {cx, cy + r + px(10)}, C_GRID)
    rl.DrawCircleLinesV({cx, cy}, r, C_CIRCLE)
    rl.DrawLineEx({cx, cy}, {p.x, cy}, px(3), C_X)
    rl.DrawLineEx({p.x, cy}, p, px(3), C_Y)
    rl.DrawLineEx({cx, cy}, p, px(2), C_ACCENT)
    rl.DrawCircleV(p, px(5), C_ACCENT)

    tx := box.x + box.height + px(8)
    rl.DrawTextEx(app.font, fmt.ctprintf("cos = % .2f", math.cos(ang)), {tx, cy - px(24)}, px(16), 0, C_X)
    rl.DrawTextEx(app.font, fmt.ctprintf("sin = % .2f", math.sin(ang)), {tx, cy + px(4)},  px(16), 0, C_Y)
}

draw_topbar :: proc() {
    x0 := app.panel.width + handle_w()
    w  := f32(rl.GetScreenWidth()) - x0
    h  := px(32)
    fsz := px(17)
    y  := (h - fsz) * 0.5
    pad := px(14)

    rl.DrawRectangleV({x0, 0}, {w, h}, fade(C_BG, 225))
    rl.DrawLineEx({x0, h}, {x0 + w, h}, px(1), C_GRID)

    cx := x0 + pad
    seg :: proc(cx: ^f32, y, fsz, gap: f32, text: cstring, color: rl.Color) {
        rl.DrawTextEx(app.font, text, {cx^, y}, fsz, 0, color)
        cx^ += rl.MeasureTextEx(app.font, text, fsz, 0).x + gap
    }
    seg(&cx, y, fsz, pad, fmt.ctprintf("FPS %d", rl.GetFPS()), C_ACCENT)
    seg(&cx, y, fsz, pad, fmt.ctprintf("prims %d", len(app.draw_cmds)), C_DIM)

    hint := app.view == .D3 ? cstring("drag orbit   ctrl+drag pan   scroll zoom   R recenter") :
                              cstring("drag pan   scroll zoom   R recenter")
    hw := rl.MeasureTextEx(app.font, hint, fsz, 0).x
    hx := x0 + w - hw - pad
    if hx > cx do rl.DrawTextEx(app.font, hint, {hx, y}, fsz, 0, C_DIM)
}
