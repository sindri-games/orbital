// The twelve. Each is its own machine, built from rings, teeth and an eye.
// The hull's radius is 1 here, the same as its collider; the rest of the
// quad, out to 2.4, is for what it throws off.
//
// tint      its colour, which its script turns as it is hurt
// params.x  which boss, the roster index
// params.y  how whole it is, 1 down to 0: it cracks and burns as this falls
// params.z  flash, 0..1: a phase change or a hit
// params.w  a number of its own; for the Spine, how many horns it has left
fn hash21(p: vec2<f32>) -> f32 {
    var q = fract(p * vec2<f32>(123.34, 456.21));
    q += dot(q, q + 45.32);
    return fract(q.x * q.y);
}
fn vnoise(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2<f32>(1.0, 0.0)), u.x),
               mix(hash21(i + vec2<f32>(0.0, 1.0)), hash21(i + vec2<f32>(1.0, 1.0)), u.x), u.y);
}
fn turn(p: vec2<f32>, a: f32) -> vec2<f32> {
    return vec2<f32>(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}
fn slab(p: vec2<f32>, at: vec2<f32>, h: vec2<f32>) -> f32 {
    let q = abs(p - at) - h;
    return length(max(q, vec2<f32>(0.0))) + min(max(q.x, q.y), 0.0);
}
fn ngon(p: vec2<f32>, n: f32, r: f32) -> f32 {
    let s = 6.2831853 / n;
    let a = atan2(p.x, p.y);
    let f = a - s * round(a / s);
    return length(p) * cos(f) - r * cos(s * 0.5);
}
// Folds the plane into n copies round the centre, each pointing up.
fn spokes(p: vec2<f32>, n: f32) -> vec2<f32> {
    let s = 6.2831853 / n;
    let a = atan2(p.x, p.y);
    let f = a - s * round(a / s);
    return vec2<f32>(sin(f), cos(f)) * length(p);
}
fn wedge(p: vec2<f32>, base: f32, tip: f32, half_width: f32) -> f32 {
    // A tapering blade from y=base to y=tip.
    let k = clamp((p.y - base) / (tip - base), 0.0, 1.0);
    let w = half_width * (1.0 - k);
    return max(abs(p.x) - w, max(base - p.y, p.y - tip)) * 0.8;
}

struct Machine {
    d: f32,      // the silhouette
    line: f32,   // distance to its lit seams
    eye: f32,    // distance to the eye
}

fn machine(kind: i32, q: vec2<f32>, t: f32, rage: f32, horns: f32) -> Machine {
    var m: Machine;
    let r = length(q);
    m.eye = r - 0.20;
    m.line = 9.0;
    switch kind {
        case 0: { // Warden: a gate with four towers
            let s = spokes(turn(q, 0.7854), 4.0);
            m.d = min(ngon(turn(q, t * 0.2), 8.0, 0.74), slab(s, vec2<f32>(0.0, 0.84), vec2<f32>(0.20, 0.20)));
            m.line = min(abs(r - 0.48), abs(ngon(turn(q, -t * 0.7), 4.0, 0.42)));
        }
        case 1: { // Harrower: scythes on a hub
            let s = spokes(turn(q, t * (0.8 + rage * 1.6)), 5.0);
            let c = s - vec2<f32>(0.16, 0.46);
            m.d = min(r - 0.46, max(length(c) - 0.56, 0.50 - length(c - vec2<f32>(0.18, 0.02))));
            m.line = abs(r - 0.34);
        }
        case 2: { // Prism: three planes that never agree
            let a = ngon(turn(q, t * 0.5), 3.0, 1.05);
            let b = ngon(turn(q, -t * 0.4 + 1.0), 3.0, 1.0);
            m.d = min(a, b);
            m.line = min(min(abs(a), abs(b)), abs(ngon(turn(q, t), 3.0, 0.52)));
        }
        case 3: { // Singularity: a hole with something orbiting the edge
            m.d = abs(r - 0.80) - 0.13 - 0.05 * sin(atan2(q.y, q.x) * 3.0 + t * 3.0);
            m.line = abs(r - 0.60);
            m.eye = 9.0;
        }
        case 4: { // Crown: points, and a ring that holds them
            let s = spokes(q, 9.0);
            m.d = min(abs(r - 0.66) - 0.13, wedge(s, 0.70, 1.22 + 0.06 * sin(t * 3.0), 0.19));
            m.d = min(m.d, r - 0.30);
            m.line = min(abs(r - 0.66), abs(s.x) + step(r, 0.30) * 9.0 + step(0.56, r) * 9.0);
        }
        case 5: { // Brood: a sac, and what is moving in it
            let wob = 0.07 * sin(atan2(q.y, q.x) * 5.0 + t * 2.2) + 0.05 * sin(atan2(q.y, q.x) * 9.0 - t * 3.0);
            m.d = r - 0.90 - wob;
            m.line = 9.0;
            for (var i = 0; i < 6; i += 1) {
                let f = f32(i);
                let at = vec2<f32>(cos(f * 1.047 + t * 0.5), sin(f * 1.047 + t * 0.5)) * (0.52 + 0.07 * sin(t * 2.0 + f * 2.1));
                m.line = min(m.line, abs(length(q - at) - 0.17));
            }
        }
        case 6: { // Mirror: one half, twice
            let k = vec2<f32>(abs(q.x) - 0.10 - 0.05 * sin(t * 1.7), q.y);
            m.d = max(ngon(k * vec2<f32>(1.25, 1.0), 4.0, 1.08), -k.x);
            m.line = min(abs(k.x - 0.12), abs(ngon(k * vec2<f32>(1.25, 1.0), 4.0, 0.66)));
        }
        case 7: { // Architect: a plan of itself
            let a = slab(turn(q, 0.7854 + t * 0.15), vec2<f32>(0.0), vec2<f32>(0.62));
            let b = slab(q, vec2<f32>(0.0), vec2<f32>(0.70));
            m.d = min(max(a, -(a + 0.24)), max(b, -(b + 0.16)));
            m.d = min(m.d, slab(turn(q, -t * 0.5), vec2<f32>(0.0), vec2<f32>(0.24)));
            let g = abs(fract(q * 4.0) - 0.5) / 4.0;
            m.line = max(min(g.x, g.y), r - 0.72);
        }
        case 8: { // Spine: a skull with mandibles
            let k = vec2<f32>(q.x, abs(q.y));
            m.d = min(length(k * vec2<f32>(0.95, 1.2)) - 0.74, wedge(vec2<f32>(k.y - 0.50, k.x), 0.2, 1.35 + 0.08 * sin(t * 6.0), 0.24));
            let horn = spokes(q, max(horns, 3.0));
            m.d = min(m.d, wedge(horn, 0.60, 1.02, 0.12));
            m.line = min(abs(k.y - 0.26), abs(length(k - vec2<f32>(0.34, 0.34)) - 0.12));
            m.eye = length(k - vec2<f32>(0.34, 0.34)) - 0.09;
        }
        case 9: { // Leviathan: most of it is dark
            let sway = 0.06 * sin(t * 1.1 + q.y * 3.0);
            let body = length((q + vec2<f32>(sway, 0.0)) * vec2<f32>(1.0, 0.94)) - 0.94;
            let s = spokes(turn(q, t * 0.1), 12.0);
            m.d = min(body, wedge(s + vec2<f32>(sin(t * 2.0 + r * 5.0) * 0.06, 0.0), 0.80, 1.36, 0.09));
            m.line = min(abs(r - 0.76), min(abs(r - 0.58), abs(r - 0.42)));
            m.eye = length(q * vec2<f32>(1.0, 2.0)) - 0.24;
        }
        case 10: { // Last Light: a star with its shutters coming off
            let s = spokes(turn(q, t * 0.22), 16.0);
            m.d = min(r - 0.62, wedge(s, 0.58, 1.10 + 0.14 * sin(t * 4.0 + floor(atan2(q.y, q.x) * 2.5)), 0.10));
            m.line = abs(r - 0.50);
            m.eye = r - 0.40;
        }
        default: { // Aegis: a core behind plates
            let s = spokes(turn(q, t * 0.3), 6.0);
            m.d = min(r - 0.46, slab(s, vec2<f32>(0.0, 0.84), vec2<f32>(0.33, 0.10)));
            m.line = min(abs(r - 0.34), abs(ngon(turn(q, -t * 0.6), 6.0, 0.44)));
        }
    }
    return m;
}

fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 4.8;
    let kind = i32(input.params.x + 0.5);
    let whole = clamp(input.params.y, 0.0, 1.0);
    let rage = 1.0 - whole;
    let flash = input.params.z;
    let t = input.time * (1.0 + rage * 0.35) + input.params.w;
    let tone = input.color.rgb;
    let m = machine(kind, q, t, rage, input.params.w);
    let r = length(q);
    let aa = max(fwidth(q.x) * 1.2, 0.002);
    let inside = smoothstep(aa, -aa, m.d);

    let slope = vec2<f32>(dpdx(m.d), -dpdy(m.d)) / max(fwidth(q.x), 0.0005);
    let light = 0.5 + 0.5 * dot(slope, normalize(vec2<f32>(-0.5, 0.8)));
    let bevel = smoothstep(-0.20, 0.0, m.d);
    let plate = 0.75 + 0.25 * vnoise(q * 6.0 + 3.0);
    var body = tone * (0.07 + 0.09 * plate) + tone * bevel * light * 0.42;
    body += tone * smoothstep(0.035, 0.0, m.line) * 0.75 + tone * exp(-m.line * 11.0) * 0.16;
    // Damage: the hull splits and there is fire under it.
    let crack = abs(vnoise(q * 3.4 + 8.0) - 0.5);
    let split = smoothstep(0.075 * rage, 0.0, crack) * smoothstep(0.12, 0.45, rage);
    body = mix(body, vec3<f32>(1.0, 0.52, 0.16) * (0.9 + 0.3 * sin(t * 11.0 + q.x * 4.0)), split);
    let rim = smoothstep(aa * 3.2, aa * 0.6, abs(m.d + aa * 1.6));
    body = mix(body, mix(tone, vec3<f32>(1.0), 0.45), rim);

    let blink = smoothstep(0.0, 0.08, abs(sin(t * 0.55)));
    let eye = smoothstep(aa, -aa, m.eye) * inside;
    let iris = mix(tone, vec3<f32>(1.0, 0.98, 0.92), smoothstep(0.0, -0.13, m.eye + 0.02));
    body = mix(body, iris * 1.05, eye * (0.35 + 0.65 * blink));
    body = mix(body, vec3<f32>(1.0), clamp(flash, 0.0, 1.0) * 0.6);

    // What it does to the space round it.
    let boil = vnoise(vec2<f32>(atan2(abs(q.y), q.x) * 3.0, r * 2.5 - t * (1.2 + rage)));
    var halo = tone * exp(-max(m.d, 0.0) * (3.6 - rage * 1.2)) * (0.42 + boil * 0.35 + flash * 0.3);
    let orbit = abs(r - 1.42 - 0.03 * sin(t * 2.0));
    let sweep = smoothstep(-0.1, 0.5, sin(atan2(q.y, q.x) * 2.0 - t * 1.3));
    halo += tone * smoothstep(aa * 2.2, 0.0, orbit) * sweep * (0.35 + rage * 0.5);
    let node = spokes(turn(q, -t * 0.65), 3.0) - vec2<f32>(0.0, 1.42);
    halo += mix(tone, vec3<f32>(1.0), 0.4) * smoothstep(0.075, 0.03, abs(node.x) + abs(node.y)) * 0.9;
    if kind == 3 { // light falling in
        let a = atan2(q.y, q.x) + 2.6 / (r + 0.25) - t * 1.6;
        halo += tone * pow(0.5 + 0.5 * sin(a * 3.0), 4.0) * smoothstep(2.2, 0.9, r) * smoothstep(0.62, 0.95, r) * 0.55;
    }
    halo *= smoothstep(2.4, 1.5, r);
    var hole = 0.0;
    if kind == 3 { hole = smoothstep(0.66 + aa, 0.66 - aa, r); }
    let a = max(max(inside, hole), clamp(max(halo.r, max(halo.g, halo.b)), 0.0, 1.0));
    var rgb = mix(halo / max(a, 0.001), body, inside);
    rgb = mix(rgb, vec3<f32>(0.0), hole * (1.0 - inside));
    return vec4<f32>(rgb, a * input.color.a);
}
