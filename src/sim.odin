package main

import "core:math"
import "core:math/linalg"
import "core:math/rand"
import rl "vendor:raylib"

GERSTNER_G  :: f32(9.81)
TRAIL_LEN   :: 256
MAX_BOIDS   :: 1000
BOID_BOUND  :: f32(3)
BOID_MARGIN :: f32(1)

GRID_HALF :: BOID_BOUND + BOID_MARGIN
GRID_MAX  :: 20

boid_cell_head: [GRID_MAX * GRID_MAX * GRID_MAX]i32   
boid_next:      [MAX_BOIDS]i32                        

Sim_State :: struct {
    spring_x:    f32,
    spring_v:    f32,
    trail:       [TRAIL_LEN]f32,
    trail_head:  int,
    trail_count: int,

    boid_pos: [MAX_BOIDS]rl.Vector3,
    boid_vel: [MAX_BOIDS]rl.Vector3,

    boid0_sep, boid0_ali, boid0_coh: rl.Vector3,
    boid0_n:   int,
}

sim: Sim_State

reset_spring :: proc() {
    sim.spring_x = 0
    sim.spring_v = 0
    sim.trail_head = 0
    sim.trail_count = 0
    sim.trail = {}
}

update_spring :: proc(dt: f32) {
    target := param(.Spring_Target)
    k      := param(.Spring_K)
    z      := param(.Spring_Damp)
    c      := 2 * z * math.sqrt(k)

    SUB :: 4
    h := dt / SUB
    for _ in 0 ..< SUB {
        a := -k * (sim.spring_x - target) - c * sim.spring_v
        sim.spring_v += a * h
        sim.spring_x += sim.spring_v * h
    }

    sim.trail[sim.trail_head] = sim.spring_x
    sim.trail_head = (sim.trail_head + 1) % TRAIL_LEN
    if sim.trail_count < TRAIL_LEN do sim.trail_count += 1
}

spring_trail_at :: proc(i: int) -> f32 {
    start := (sim.trail_head - sim.trail_count + TRAIL_LEN) % TRAIL_LEN
    return sim.trail[(start + i) % TRAIL_LEN]
}

reset_boids :: proc() {
    state := rand.create(0x1234567)
    gen   := rand.default_random_generator(&state)
    sim.boid0_n = 0
    for i in 0 ..< MAX_BOIDS {
        sim.boid_pos[i] = {
            rand.float32_range(-BOID_BOUND, BOID_BOUND, gen),
            rand.float32_range(-BOID_BOUND, BOID_BOUND, gen),
            rand.float32_range(-BOID_BOUND, BOID_BOUND, gen),
        }
        sim.boid_vel[i] = {
            rand.float32_range(-1, 1, gen),
            rand.float32_range(-1, 1, gen),
            rand.float32_range(-1, 1, gen),
        }
    }
}

cell_axis :: proc(coord, cell: f32, dim: int) -> int {
    return clamp(int((coord + GRID_HALF) / cell), 0, dim - 1)
}

cell_index :: proc(p: rl.Vector3, cell: f32, dim: int) -> int {
    return cell_axis(p.x, cell, dim) + cell_axis(p.y, cell, dim) * dim + cell_axis(p.z, cell, dim) * dim * dim
}

boid_steers :: proc(i, count: int, vision, cell: f32, dim: int) -> (sep, ali, coh: rl.Vector3, n: int) {
    pi := sim.boid_pos[i]
    v2 := vision * vision
    cx := cell_axis(pi.x, cell, dim)
    cy := cell_axis(pi.y, cell, dim)
    cz := cell_axis(pi.z, cell, dim)
    center: rl.Vector3
    for oz in max(cz - 1, 0) ..= min(cz + 1, dim - 1) {
        for oy in max(cy - 1, 0) ..= min(cy + 1, dim - 1) {
            for ox in max(cx - 1, 0) ..= min(cx + 1, dim - 1) {
                j := int(boid_cell_head[ox + oy * dim + oz * dim * dim])
                for j >= 0 {
                    if j != i {
                        d := sim.boid_pos[j] - pi
                        dist2 := linalg.dot(d, d)
                        if dist2 <= v2 && dist2 >= 1e-6 {
                            n += 1
                            sep -= d / dist2
                            ali += sim.boid_vel[j]
                            center += sim.boid_pos[j]
                        }
                    }
                    j = int(boid_next[j])
                }
            }
        }
    }
    if n > 0 {
        ali /= f32(n)
        center /= f32(n)
        coh = center - pi
    }
    return
}

boid_boundary :: proc(p: rl.Vector3) -> rl.Vector3 {
    edge :: proc(c: f32) -> f32 {
        lim := BOID_BOUND - BOID_MARGIN
        if c >  lim do return -(c - lim) / BOID_MARGIN
        if c < -lim do return (-c - lim) / BOID_MARGIN
        return 0
    }
    return {edge(p.x), edge(p.y), edge(p.z)}
}

update_boids :: proc(dt: f32) {
    count  := min(int(param(.Boid_Count)), MAX_BOIDS)
    vision := param(.Boid_Vision)
    w_sep  := param(.Boid_Sep)
    w_ali  := param(.Boid_Align)
    w_coh  := param(.Boid_Cohesion)
    speed  := param(.Boid_Speed)

    size := f32(2 * GRID_HALF)
    dim  := clamp(int(size / vision), 1, GRID_MAX)
    cell := size / f32(dim)
    for c in 0 ..< dim * dim * dim do boid_cell_head[c] = -1
    for i in 0 ..< count {
        idx := cell_index(sim.boid_pos[i], cell, dim)
        boid_next[i] = boid_cell_head[idx]
        boid_cell_head[idx] = i32(i)
    }

    new_vel: [MAX_BOIDS]rl.Vector3
    for i in 0 ..< count {
        sep, ali, coh, n := boid_steers(i, count, vision, cell, dim)
        if i == 0 {
            sim.boid0_sep, sim.boid0_ali, sim.boid0_coh, sim.boid0_n = sep, ali, coh, n
        }
        steer := boid_boundary(sim.boid_pos[i]) * 3
        if n > 0 {
            steer += linalg.normalize0(sep) * w_sep
            steer += linalg.normalize0(ali) * w_ali
            steer += linalg.normalize0(coh) * w_coh
        }
        v := sim.boid_vel[i] + steer * dt * 4
        sp := linalg.length(v)
        v = sp > 1e-4 ? v / sp * speed : rl.Vector3{speed, 0, 0}
        new_vel[i] = v
    }
    for i in 0 ..< count {
        sim.boid_vel[i] = new_vel[i]
        sim.boid_pos[i] += sim.boid_vel[i] * dt
    }
}
