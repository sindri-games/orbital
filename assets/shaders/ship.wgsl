// The player's four hulls.
//
// tint      the hull's colour
// params.x  hull: 0 Strider, 1 Bastion, 2 Kestrel, 3 Oracle
// params.y  thrust, 0..1, and overdrive above that
// params.z  white, 0..1: the blink while it cannot be hurt
// params.w  bank, -1..1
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
// x: the spine of the ship; y: its wings, which sit lower and catch less light.
fn hull(kind: i32, m: vec2<f32>) -> vec2<f32> {
    if kind == 1 {
        return vec2<f32>(min(tri(m, vec2<f32>(0.0, 0.66), vec2<f32>(0.26, 0.12), vec2<f32>(0.0, -0.44)), slab(m, vec2<f32>(0.0, -0.10), vec2<f32>(0.20, 0.34))),
                         min(slab(m, vec2<f32>(0.40, -0.06), vec2<f32>(0.11, 0.36)), slab(m, vec2<f32>(0.24, -0.14), vec2<f32>(0.18, 0.16))));
    }
    if kind == 2 {
        return vec2<f32>(tri(m, vec2<f32>(0.0, 0.92), vec2<f32>(0.13, -0.10), vec2<f32>(0.0, -0.46)),
                         min(tri(m, vec2<f32>(0.06, 0.24), vec2<f32>(0.64, -0.56), vec2<f32>(0.10, -0.26)), tri(m, vec2<f32>(0.06, -0.24), vec2<f32>(0.26, -0.66), vec2<f32>(0.04, -0.44))));
    }
    if kind == 3 {
        let ring = max(abs(length(m - vec2<f32>(0.0, -0.06)) - 0.46) - 0.055, -(m.y + 0.02 + (0.2 - m.x)));
        return vec2<f32>(min(tri(m, vec2<f32>(0.0, 0.74), vec2<f32>(0.18, 0.0), vec2<f32>(0.0, -0.40)), length(m) - 0.17), ring);
    }
    return vec2<f32>(tri(m, vec2<f32>(0.0, 0.84), vec2<f32>(0.19, -0.06), vec2<f32>(0.0, -0.46)),
                     min(tri(m, vec2<f32>(0.08, 0.26), vec2<f32>(0.56, -0.46), vec2<f32>(0.12, -0.34)), slab(m, vec2<f32>(0.42, -0.22), vec2<f32>(0.035, 0.26))));
}
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    var q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 3.4;
    let bank = input.params.w;
    q.x = q.x / (1.0 - abs(bank) * 0.26) + bank * 0.03;
    let m = vec2<f32>(abs(q.x), q.y);
    let kind = i32(input.params.x + 0.5);
    let t = input.time;
    let tone = input.color.rgb;
    let parts = hull(kind, m);
    let d = min(parts.x, parts.y);
    let aa = max(fwidth(q.x), 0.002);
    let inside = smoothstep(aa, -aa, d);
    let side = 1.0 + bank * sign(q.x) * 0.45;

    var wing = tone * (0.16 + 0.30 * smoothstep(-0.10, 0.0, parts.y)) * side;
    wing = mix(wing, mix(tone, vec3<f32>(1.0), 0.25) * side, smoothstep(aa * 2.4, aa * 0.5, abs(parts.y + aa * 1.2)));
    var spine = mix(vec3<f32>(0.50, 0.56, 0.62), vec3<f32>(0.96, 0.97, 1.0), smoothstep(0.0, 0.16, m.x)) * (0.62 + 0.34 * side - m.x * 1.2);
    spine = mix(spine, tone, smoothstep(aa * 2.2, aa * 0.4, abs(parts.x + aa)) * 0.7);
    let canopy = length((q - vec2<f32>(0.0, 0.16)) * vec2<f32>(1.9, 1.0)) - 0.15;
    spine = mix(spine, tone * 0.35 + vec3<f32>(0.5) * smoothstep(0.10, 0.0, length(q - vec2<f32>(-0.03, 0.22))), smoothstep(aa, -aa, canopy));
    var body = mix(wing, spine, smoothstep(aa, -aa, parts.x));
    body = mix(body, vec3<f32>(1.0), input.params.z);

    let thrust = clamp(input.params.y, 0.0, 1.0);
    let over = max(input.params.y - 1.0, 0.0);
    var jets = 0.0;
    var spread = 0.13;
    if kind == 1 { spread = 0.38; }
    if kind == 3 { spread = 0.0; }
    let tail = max(-q.y - 0.36, 0.0);
    let reach = 0.16 + thrust * 0.48 + over * 0.3;
    let flicker = 0.82 + 0.18 * sin(t * 47.0 + q.y * 14.0);
    let x = m.x - spread;
    jets = exp(-pow(x * (12.0 + tail * 9.0), 2.0)) * smoothstep(reach, 0.0, tail) * step(0.001, tail) * flicker;
    let flame = mix(tone, vec3<f32>(1.0), smoothstep(0.3, 0.95, jets)) * jets * 1.5;
    let halo = tone * exp(-max(d, 0.0) * 5.5) * (0.26 + over * 0.4) * smoothstep(1.7, 1.0, length(q)) + flame;
    let a = max(inside, clamp(max(halo.r, max(halo.g, halo.b)), 0.0, 1.0));
    return vec4<f32>(mix(halo / max(a, 0.001), body, inside), a * input.color.a);
}
