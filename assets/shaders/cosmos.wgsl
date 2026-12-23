// The place each sector is. One full-screen sprite, no textures.
//
// params.x  where: 0 the title, 1..5 the sectors; a fraction is a crossing
// params.y  threat, 0..1: a boss's presence and how hurt it is
// params.z  distance flown, which scrolls the stars
// params.w  a shockwave's age in seconds, negative when there is none
// color.rg  the ship's place (x/40+0.5, y/40+0.5), for parallax and the grid
// color.ba  the shockwave's place, the same way
fn hash21(p: vec2<f32>) -> f32 {
    var q = fract(p * vec2<f32>(123.34, 456.21));
    q += dot(q, q + 45.32);
    return fract(q.x * q.y);
}
fn hash22(p: vec2<f32>) -> vec2<f32> {
    let n = hash21(p);
    return vec2<f32>(n, hash21(p + n + 7.13));
}
fn vnoise(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2<f32>(1.0, 0.0)), u.x),
               mix(hash21(i + vec2<f32>(0.0, 1.0)), hash21(i + vec2<f32>(1.0, 1.0)), u.x), u.y);
}
fn fbm(p0: vec2<f32>) -> f32 {
    var p = p0;
    var a = 0.5;
    var v = 0.0;
    for (var i = 0; i < 4; i += 1) {
        v += a * vnoise(p);
        p = vec2<f32>(p.x * 1.62 + p.y * 1.18, p.y * 1.62 - p.x * 1.18) + 3.7;
        a *= 0.5;
    }
    return v;
}
fn turn(p: vec2<f32>, a: f32) -> vec2<f32> {
    return vec2<f32>(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

fn stars(p: vec2<f32>, scale: f32, density: f32, time: f32) -> f32 {
    let g = p * scale;
    let cell = floor(g);
    let r = hash22(cell);
    if r.x > density { return 0.0; }
    let at = fract(g) - 0.5 - (hash22(cell + 9.1) - 0.5) * 0.7;
    let size = 0.018 + r.y * r.y * 0.05;
    let twinkle = 0.65 + 0.35 * sin(time * (1.0 + r.y * 2.5) + r.x * 90.0);
    let d = length(at);
    return (smoothstep(size, size * 0.2, d) + 0.10 * size / (d * d * 40.0 + size)) * twinkle;
}

// A lit sphere: returns rgb and how much of the sky it covers.
fn globe(p: vec2<f32>, at: vec2<f32>, r: f32, light: vec3<f32>) -> vec4<f32> {
    let q = (p - at) / r;
    let d2 = dot(q, q);
    if d2 >= 1.0 { return vec4<f32>(0.0, 0.0, 0.0, 0.0); }
    let n = vec3<f32>(q, sqrt(1.0 - d2));
    return vec4<f32>(n, max(dot(n, normalize(light)), 0.0) + 0.0001);
}

fn sky_drift(p: vec2<f32>, t: f32) -> vec3<f32> {
    // Outer Drift: an ice giant and its rings, seen from the night side.
    let at = vec2<f32>(-0.95, -0.62);
    let r = 1.02;
    var c = vec3<f32>(0.004, 0.008, 0.020);
    let cloud = fbm(p * 1.3 + vec2<f32>(t * 0.01, 3.0));
    c += vec3<f32>(0.010, 0.030, 0.060) * cloud * cloud * 1.6;
    let light = vec3<f32>(0.75, 0.62, 0.18);
    let g = globe(p, at, r, light);
    let rim = length(p - at) / r;
    let lit_side = max(dot(normalize(p - at), normalize(light.xy)), 0.0);
    c += vec3<f32>(0.10, 0.36, 0.72) * exp(-max(rim - 1.0, 0.0) * 11.0) * lit_side * lit_side * 0.55 * step(1.0, rim);
    if g.w > 0.0 {
        let band = fbm(vec2<f32>(g.y * 7.0 + fbm(g.xy * 3.0 + t * 0.02) * 1.2, g.x * 0.8 + t * 0.015));
        let body = mix(vec3<f32>(0.02, 0.11, 0.24), vec3<f32>(0.16, 0.46, 0.66), band);
        let fresnel = pow(1.0 - g.z, 3.0);
        c = body * pow(g.w, 1.4) * 0.75 + vec3<f32>(0.12, 0.45, 0.85) * fresnel * g.w * 1.3;
    }
    let q = turn(p - at, 0.42) * vec2<f32>(1.0, 4.6);
    let ring = length(q) / r;
    let behind = select(1.0, 0.0, g.w > 0.0 && turn(p - at, 0.42).y > 0.0);
    let grain = 0.55 + 0.45 * vnoise(vec2<f32>(ring * 46.0, 1.0));
    let span = smoothstep(1.28, 1.36, ring) * smoothstep(2.15, 1.95, ring) * (1.0 - 0.8 * smoothstep(0.03, 0.0, abs(ring - 1.72)));
    c += vec3<f32>(0.22, 0.34, 0.42) * span * grain * behind * 0.32;
    return c;
}

fn sky_ember(p: vec2<f32>, t: f32) -> vec3<f32> {
    // Ember Belt: a world breaking open underneath the fight.
    let at = vec2<f32>(0.55, -2.05);
    let r = 1.72;
    var c = vec3<f32>(0.020, 0.007, 0.006);
    let smoke = fbm(p * 1.5 + vec2<f32>(-t * 0.02, t * 0.01));
    c += vec3<f32>(0.110, 0.030, 0.012) * smoke * smoke * 1.3;
    let d = length(p - at) / r;
    c += vec3<f32>(0.95, 0.26, 0.05) * exp(-max(d - 1.0, 0.0) * 6.5) * 0.42 * step(1.0, d);
    let g = globe(p, at, r, vec3<f32>(0.2, 0.8, 0.5));
    if g.w > 0.0 {
        let uv = g.xy / (0.35 + g.z) * 2.6 + vec2<f32>(t * 0.006, 0.0);
        let crack = abs(fbm(uv * 1.7) - 0.47);
        let lava = smoothstep(0.055, 0.0, crack);
        let glow = exp(-crack * 16.0);
        c = vec3<f32>(0.045, 0.018, 0.014) * (0.4 + g.w);
        c += vec3<f32>(1.0, 0.30, 0.05) * (lava * 0.75 + glow * 0.24) * (0.75 + 0.25 * sin(t * 0.7 + uv.x * 2.0));
        c += vec3<f32>(1.0, 0.36, 0.08) * pow(1.0 - g.z, 4.0) * 0.6;
    }
    // Sparks thrown up off it.
    let up = vec2<f32>(p.x + sin(p.y * 3.0 + t * 0.4) * 0.05, p.y - t * 0.10);
    c += vec3<f32>(1.0, 0.42, 0.10) * stars(up, 5.0, 0.16, t * 3.0) * 0.5;
    return c;
}

fn sky_violet(p: vec2<f32>, t: f32) -> vec3<f32> {
    // Violet Wake: a pulsar sweeping its beams through its own remains.
    let at = vec2<f32>(0.62, 0.38);
    let q = p - at;
    let warp = vec2<f32>(fbm(p * 1.4 + t * 0.012), fbm(p * 1.4 + 5.2 - t * 0.010));
    let n = fbm(p * 1.8 + warp * 2.4);
    let veins = pow(1.0 - abs(n * 2.0 - 1.0), 5.0);
    var c = vec3<f32>(0.012, 0.005, 0.028);
    c += mix(vec3<f32>(0.090, 0.018, 0.170), vec3<f32>(0.020, 0.060, 0.200), warp.x) * n * n * 1.7;
    c += vec3<f32>(0.62, 0.16, 0.70) * veins * 0.13;
    let d = length(q);
    let a = atan2(q.y, q.x) - t * 0.35;
    let beam = pow(abs(cos(a)), 90.0) * exp(-d * 0.9);
    c += vec3<f32>(0.50, 0.38, 1.0) * beam * 0.34;
    c += vec3<f32>(0.80, 0.70, 1.0) * (0.0035 / (d * d + 0.0016)) * (0.8 + 0.2 * sin(t * 5.0));
    let shell = abs(d - 0.52 - 0.05 * vnoise(vec2<f32>(a * 3.0, t * 0.1)));
    c += vec3<f32>(0.72, 0.20, 0.85) * exp(-shell * 22.0) * 0.10;
    return c;
}

fn sky_lattice(p: vec2<f32>, t: f32) -> vec3<f32> {
    // Null Lattice: a caged star. The cage is still working.
    let at = vec2<f32>(-0.50, 0.30);
    let q = p - at;
    let d = length(q);
    var c = vec3<f32>(0.003, 0.014, 0.014);
    c += vec3<f32>(0.020, 0.140, 0.110) * exp(-d * 1.35) * 0.9;
    let r = 0.88;
    if d < r {
        let z = sqrt(r * r - d * d) / r;
        let m = turn(q / r, 0.35);
        let lon = asin(clamp(m.x / max(sqrt(1.0 - m.y * m.y), 0.02), -1.0, 1.0));
        let lat = asin(clamp(m.y, -1.0, 1.0));
        let cell = vec2<f32>(lon + t * 0.03, lat) * 5.2;
        let edge = min(abs(fract(cell.x) - 0.5), abs(fract(cell.y) - 0.5));
        let id = floor(cell);
        let open = step(0.50, hash21(id + floor(t * 0.12 + hash21(id) * 8.0)));
        let star = vec3<f32>(0.55, 1.0, 0.82) * (0.35 + 0.65 * z);
        let plate = vec3<f32>(0.006, 0.028, 0.028) + vec3<f32>(0.05, 0.22, 0.18) * smoothstep(0.42, 0.50, max(abs(fract(cell.x) - 0.5), abs(fract(cell.y) - 0.5)));
        c = mix(plate, star * 0.42, open * smoothstep(0.02, 0.10, 0.5 - max(abs(fract(cell.x) - 0.5), abs(fract(cell.y) - 0.5))));
        c += vec3<f32>(0.1, 0.7, 0.5) * pow(1.0 - z, 5.0) * 0.4 + edge * 0.0;
    }
    c += vec3<f32>(0.15, 0.95, 0.70) * exp(-abs(d - r) * 26.0) * 0.20;
    return c;
}

// The hole at the bottom of all this, and the light going round it.
fn sky_hole(p: vec2<f32>, at: vec2<f32>, size: f32, t: f32, hot: vec3<f32>, cool: vec3<f32>) -> vec3<f32> {
    let q = turn((p - at) / size, -0.30);
    let d = length(q);
    var c = vec3<f32>(0.006, 0.003, 0.010);
    // The sky near it is dragged round.
    let drag = turn(p - at, 1.1 / (d * d + 0.55));
    let n = fbm(drag * 1.7 + 2.0);
    c += cool * n * n * 0.26;
    // The disk, tilted toward us.
    let e = vec2<f32>(q.x, q.y * 4.4);
    let er = length(e);
    let ang = atan2(e.y, e.x);
    let flow = fbm(vec2<f32>(er * 3.2 - t * 0.05, ang * 1.3 + 9.0 / (er + 0.5) + t * 0.22));
    // atan2 has a seam at pi; the second sample is turned away from it.
    let ang2 = atan2(-e.y, -e.x);
    let flow2 = fbm(vec2<f32>(er * 3.2 - t * 0.05 + 11.0, ang2 * 1.3 + 9.0 / (er + 0.5) + t * 0.22));
    let grain = mix(flow2, flow, smoothstep(-0.4, 0.4, e.x));
    let disk = smoothstep(1.08, 1.45, er) * exp(-max(er - 1.45, 0.0) * 0.95);
    // The side coming toward us is brighter.
    let beaming = 0.45 + 0.85 * smoothstep(1.8, -1.8, q.x);
    let heat = mix(cool, hot, exp(-max(er - 1.3, 0.0) * 0.8));
    let disk_light = heat * disk * (0.25 + grain * grain * 3.2) * beaming;
    let front = step(q.y, 0.0);
    c += disk_light * (1.0 - front) * smoothstep(0.90, 1.04, d);
    // Light bent over the top: the far side of the same disk.
    let arch = exp(-pow((d - 1.17) * 7.5, 2.0));
    c += hot * arch * (0.32 + 0.55 * vnoise(vec2<f32>(ang * 2.0 + t * 0.3, d * 8.0))) * beaming * 0.75;
    c *= smoothstep(0.93, 1.02, d);
    c += hot * exp(-pow((d - 1.03) * 42.0, 2.0)) * 0.95 * beaming;
    c += disk_light * front;
    c += hot * 0.05 / (d * d + 0.7);
    return c;
}

fn place(which: f32, p: vec2<f32>, t: f32) -> vec3<f32> {
    if which < 0.5 {
        return sky_hole(p, vec2<f32>(0.52, 0.06), 0.40, t, vec3<f32>(1.0, 0.62, 0.26), vec3<f32>(0.46, 0.13, 0.05));
    }
    if which < 1.5 { return sky_drift(p, t); }
    if which < 2.5 { return sky_ember(p, t); }
    if which < 3.5 { return sky_violet(p, t); }
    if which < 4.5 { return sky_lattice(p, t); }
    return sky_hole(p, vec2<f32>(0.0, 0.16), 0.46, t, vec3<f32>(1.0, 0.40, 0.30), vec3<f32>(0.42, 0.03, 0.12)) * 0.72;
}

fn accent(which: f32) -> vec3<f32> {
    if which < 0.5 { return vec3<f32>(0.9, 0.5, 0.2); }
    if which < 1.5 { return vec3<f32>(0.12, 0.52, 0.95); }
    if which < 2.5 { return vec3<f32>(1.0, 0.30, 0.10); }
    if which < 3.5 { return vec3<f32>(0.55, 0.22, 1.0); }
    if which < 4.5 { return vec3<f32>(0.10, 0.95, 0.65); }
    return vec3<f32>(1.0, 0.12, 0.25);
}

fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let t = input.time;
    let world = input.world_position.xy;
    let ship = (input.color.rg - 0.5) * 40.0;
    let drift = ship * 0.006;
    var p = world / 5.5;

    let flight = params_clean(input.params.z);
    let where_from = floor(input.params.x);
    let crossing = input.params.x - where_from;

    // A shockwave bends everything behind it.
    var push = vec2<f32>(0.0);
    var crest = 0.0;
    if input.params.w >= 0.0 {
        let away = world - (input.color.ba - 0.5) * 40.0;
        let far = length(away);
        let front = far - input.params.w * 13.0;
        crest = exp(-front * front * 0.9) * max(1.0 - input.params.w * 0.9, 0.0);
        push = away / max(far, 0.01) * crest;
    }
    p -= push * 0.055;

    var c = place(where_from, p - drift, t);
    if crossing > 0.001 {
        // Crossing sectors: the sky streaks past and the next one is there.
        c = mix(c, place(where_from + 1.0, p - drift, t), smoothstep(0.25, 0.75, crossing));
    }
    let speed = sin(crossing * 3.14159);

    let scroll = vec2<f32>(0.0, flight);
    let bright = dot(c, vec3<f32>(0.3, 0.6, 0.1));
    let sky = max(1.0 - bright * 9.0, 0.0);
    var s = stars(p - drift * 1.4 + scroll * 0.010, 11.0, 0.22, t) * 0.55;
    s += stars(p - drift * 3.0 + scroll * 0.024 + 4.0, 6.0, 0.20, t) * 0.9;
    c += vec3<f32>(0.80, 0.88, 1.0) * s * sky;
    if speed > 0.01 {
        let lane = floor(p.x * 90.0);
        let run = fract(p.y * 0.35 + t * (1.6 + hash21(vec2<f32>(lane, 2.0)) * 2.0) + hash21(vec2<f32>(lane, 5.0)));
        let streak = step(0.80, hash21(vec2<f32>(lane, 8.0))) * pow(run, 7.0) * smoothstep(0.5, 0.2, abs(fract(p.x * 90.0) - 0.5));
        c += mix(accent(where_from), accent(where_from + 1.0), crossing) * streak * speed * 0.45;
    }

    // The field: a sheet the ship and every shockwave dents.
    // Its width on screen is measured outside the branch: browsers refuse a
    // derivative inside one, though the native renderer does not mind.
    let to_ship = world - ship;
    let near = exp(-dot(to_ship, to_ship) * 0.16);
    let g = (world - to_ship * near * 0.10 - push * 0.55) / 1.1 + vec2<f32>(0.0, flight * 0.05);
    let w = fwidth(g);
    if where_from + crossing >= 0.5 {
        let line = max(1.0 - abs(fract(g.x - 0.5) - 0.5) / max(w.x * 1.15, 0.0001), 1.0 - abs(fract(g.y - 0.5) - 0.5) / max(w.y * 1.15, 0.0001));
        let tone = mix(accent(where_from), accent(min(where_from + 1.0, 5.0)), crossing);
        let threat = mix(tone, vec3<f32>(1.0, 0.10, 0.12), input.params.y * 0.7);
        // Pulled down so ships and shots own the brightest and most saturated
        // light on the screen.
        let grey = dot(c, vec3<f32>(0.3, 0.6, 0.1));
        c = mix(vec3<f32>(grey), c, 0.80) * 0.40;
        c += threat * max(line, 0.0) * (0.035 + near * 0.16 + crest * 0.75 + input.params.y * 0.03);
        c += threat * crest * 0.035;
        c += vec3<f32>(0.10, 0.0, 0.01) * input.params.y * dot(p, p) * 0.12;
    }
    // Break up banding in the darks.
    c += (hash21(world * 91.7 + fract(t)) - 0.5) * 0.0035;
    return vec4<f32>(max(c, vec3<f32>(0.0)), 1.0);
}

fn params_clean(value: f32) -> f32 {
    return value - floor(value / 1000.0) * 1000.0;
}
