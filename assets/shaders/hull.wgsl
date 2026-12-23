// Every regular enemy, drawn from a silhouette rather than a texture.
//
// tint      the archetype's colour; alpha how solid it is
// params.x  archetype, the roster index (2 is the charger)
// params.y  a number of its own, so no two flicker together
// params.z  heat, 0..1: a hit, or a charge building
// params.w  elite trait + 1, or 0
fn seg(p: vec2<f32>, a: vec2<f32>, b: vec2<f32>, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
fn tri(p: vec2<f32>, a: vec2<f32>, b: vec2<f32>, c: vec2<f32>) -> f32 {
    let e0 = b - a; let e1 = c - b; let e2 = a - c;
    let v0 = p - a; let v1 = p - b; let v2 = p - c;
    let q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
    let q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
    let q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
    let s = sign(e0.x * e2.y - e0.y * e2.x);
    let d = min(min(vec2<f32>(dot(q0, q0), s * (v0.x * e0.y - v0.y * e0.x)),
                    vec2<f32>(dot(q1, q1), s * (v1.x * e1.y - v1.y * e1.x))),
                    vec2<f32>(dot(q2, q2), s * (v2.x * e2.y - v2.y * e2.x)));
    return -sqrt(d.x) * sign(d.y);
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
fn turn(p: vec2<f32>, a: f32) -> vec2<f32> {
    return vec2<f32>(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

// Nose up, mirrored: x is already folded to one side.
fn silhouette(kind: i32, m: vec2<f32>, q: vec2<f32>, t: f32, heat: f32) -> f32 {
    let flap = sin(t * 7.0) * 0.05;
    switch kind {
        case 0: { // scout: a dart with swept fins
            return min(tri(m, vec2<f32>(0.0, 0.62), vec2<f32>(0.30, -0.30), vec2<f32>(0.0, -0.12)),
                       tri(m, vec2<f32>(0.12, 0.08), vec2<f32>(0.56, -0.48), vec2<f32>(0.16, -0.22)));
        }
        case 1: { // grunt: a pincered bug
            let body = length(m * vec2<f32>(1.15, 0.9) - vec2<f32>(0.0, -0.06)) - 0.36;
            let jaw = tri(m, vec2<f32>(0.20, 0.16), vec2<f32>(0.50, 0.30), vec2<f32>(0.16 + flap, 0.66));
            return min(body, min(jaw, tri(m, vec2<f32>(0.24, -0.02), vec2<f32>(0.64, -0.30 + flap), vec2<f32>(0.20, -0.32))));
        }
        case 2: { // charger: all lance
            return min(tri(m, vec2<f32>(0.0, 0.86), vec2<f32>(0.20 + heat * 0.05, -0.18), vec2<f32>(0.0, -0.32)),
                       tri(m, vec2<f32>(0.10, 0.02), vec2<f32>(0.52, -0.56), vec2<f32>(0.12, -0.34)));
        }
        case 3: { // bulwark: a plated hexagon
            return min(ngon(turn(q, 0.5236), 6.0, 0.52), slab(m, vec2<f32>(0.56, 0.0), vec2<f32>(0.09, 0.30)));
        }
        case 4: { // orbiter: a crescent
            return max(length(q) - 0.56, 0.40 - length(q - vec2<f32>(0.0, 0.34)));
        }
        case 5: { // eight-gun star
            let a = atan2(q.x, q.y);
            let s = 6.2831853 / 8.0;
            let f = a - s * round(a / s);
            let l = length(q);
            return min(l - 0.34, slab(vec2<f32>(l * sin(f), l * cos(f)), vec2<f32>(0.0, 0.42), vec2<f32>(0.055, 0.22)));
        }
        case 6: { // skirmisher: twin booms
            return min(tri(m, vec2<f32>(0.0, 0.30), vec2<f32>(0.38, -0.20), vec2<f32>(0.0, -0.36)),
                       slab(m, vec2<f32>(0.38, 0.10), vec2<f32>(0.07, 0.44)));
        }
        case 7: { // mite
            return min(tri(m, vec2<f32>(0.0, 0.52), vec2<f32>(0.34, -0.36), vec2<f32>(0.0, -0.16)),
                       seg(m, vec2<f32>(0.20, -0.10), vec2<f32>(0.52, 0.22 + flap * 2.0), 0.045));
        }
        case 8: { // gunship: broad wings, one chin gun
            return min(min(tri(m, vec2<f32>(0.0, 0.24), vec2<f32>(0.70, -0.22), vec2<f32>(0.0, -0.34)), length(q - vec2<f32>(0.0, 0.02)) - 0.24),
                       slab(m, vec2<f32>(0.0, 0.40), vec2<f32>(0.06, 0.26)));
        }
        case 9: { // artillery: a long gun with a ship behind it
            return min(slab(m, vec2<f32>(0.0, 0.26), vec2<f32>(0.075, 0.58)),
                       min(ngon(q + vec2<f32>(0.0, 0.26), 6.0, 0.36), slab(m, vec2<f32>(0.34, -0.40), vec2<f32>(0.10, 0.18))));
        }
        case 10: { // twin: two hulls joined
            return min(tri(m - vec2<f32>(0.30, 0.0), vec2<f32>(0.0, 0.62), vec2<f32>(0.20, -0.46), vec2<f32>(-0.14, -0.40)),
                       slab(m, vec2<f32>(0.0, -0.10), vec2<f32>(0.26, 0.07)));
        }
        case 11: { // burrower: a drill
            let tooth = 0.05 * sin(q.y * 26.0 - t * 14.0);
            return min(tri(m, vec2<f32>(0.0, 0.72), vec2<f32>(0.38 + tooth, -0.10), vec2<f32>(0.0, -0.14)),
                       slab(m, vec2<f32>(0.0, -0.32), vec2<f32>(0.26, 0.20)));
        }
        case 12: { // manta
            let wing = tri(m, vec2<f32>(0.0, 0.34), vec2<f32>(0.76, 0.02 + flap * 2.0), vec2<f32>(0.0, -0.30));
            return min(wing, seg(m, vec2<f32>(0.0, -0.20), vec2<f32>(0.02, -0.72), 0.035));
        }
        case 13: { // fan: five barrels on a drum
            let a = clamp(atan2(q.x, q.y), -0.95, 0.95);
            let f = atan2(q.x, q.y) - 0.42 * round(a / 0.42);
            let l = length(q);
            return min(length(q + vec2<f32>(0.0, 0.08)) - 0.38, slab(vec2<f32>(l * sin(f), l * cos(f)), vec2<f32>(0.0, 0.46), vec2<f32>(0.05, 0.22)));
        }
        default: { // phaser: a thing that is not quite here
            let split = 0.06 + 0.05 * sin(t * 9.0);
            let s = m - vec2<f32>(split, 0.0);
            return max(tri(s, vec2<f32>(0.0, 0.66), vec2<f32>(0.46, -0.48), vec2<f32>(0.0, -0.14)), -s.x);
        }
    }
}

fn trait_color(trait_id: f32) -> vec3<f32> {
    if trait_id < 1.5 { return vec3<f32>(1.0, 0.74, 0.22); }
    if trait_id < 2.5 { return vec3<f32>(1.0, 0.24, 0.20); }
    if trait_id < 3.5 { return vec3<f32>(0.32, 0.92, 1.0); }
    if trait_id < 4.5 { return vec3<f32>(0.44, 1.0, 0.48); }
    return vec3<f32>(0.86, 0.42, 1.0);
}

fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 3.0;
    let m = vec2<f32>(abs(q.x), q.y);
    let kind = i32(input.params.x + 0.5);
    let t = input.time + input.params.y;
    let heat = input.params.z;
    let tone = input.color.rgb;

    let d = silhouette(kind, m, q, t, heat);
    let aa = max(fwidth(d), 0.002);
    let inside = smoothstep(aa, -aa, d);

    // Lit from the upper left: the distance field is the bevel.
    let slope = vec2<f32>(dpdx(d), -dpdy(d)) / aa;
    let bevel = smoothstep(-0.16, 0.0, d);
    let light = 0.5 + 0.5 * dot(slope, normalize(vec2<f32>(-0.6, 0.8)));
    var body = tone * (0.10 + 0.16 * (q.y + 0.6)) + tone * bevel * light * 0.55;
    // Panel lines, and the engine or eye at the heart of it.
    body *= 1.0 - 0.45 * smoothstep(aa * 1.6, 0.0, abs(d + 0.13));
    let beat = 0.75 + 0.25 * sin(t * 6.0);
    let heart = length(q * vec2<f32>(1.0, 0.85) + vec2<f32>(0.0, 0.04));
    body += mix(tone, vec3<f32>(1.0), 0.65) * smoothstep(0.15, 0.04, heart) * beat * 1.2;
    let rim = smoothstep(aa * 2.6, aa * 0.6, abs(d + aa * 1.2));
    body = mix(body, mix(tone, vec3<f32>(1.0), 0.35), rim * 0.95);
    body = mix(body, vec3<f32>(1.0, 0.98, 0.94), clamp(heat, 0.0, 1.0) * 0.9);

    // What it burns, behind it.
    let tail = max(-q.y - 0.18, 0.0);
    let plume = exp(-pow(q.x * (7.0 + tail * 4.0), 2.0)) * exp(-tail * 3.4) * step(0.02, tail) * (0.7 + 0.3 * sin(t * 31.0 + q.y * 9.0));
    let glow = exp(-max(d, 0.0) * (5.0 - heat * 2.0)) * (0.34 + heat * 0.7);
    var halo = tone * (glow + plume * 0.8);

    let trait_id = input.params.w;
    if trait_id > 0.5 {
        let c = trait_color(trait_id);
        let shell = abs(d - 0.20 - 0.03 * sin(t * 4.0));
        let a = atan2(q.y, q.x) + t * 1.6;
        let broken = smoothstep(-0.2, 0.2, sin(a * 3.0 + trait_id));
        halo += c * (smoothstep(aa * 2.6, 0.0, shell) * (0.35 + broken * 1.1) + exp(-shell * 9.0) * 0.30);
        body = mix(body, c, rim * 0.6);
    }
    let edge = smoothstep(1.5, 1.05, length(q));
    halo *= edge;
    let a = max(inside, clamp(max(halo.r, max(halo.g, halo.b)), 0.0, 1.0));
    let rgb = mix(halo / max(a, 0.001), body, inside);
    return vec4<f32>(rgb, a * input.color.a);
}
