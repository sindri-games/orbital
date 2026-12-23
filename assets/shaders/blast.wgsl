// An explosion, or the ring an attack throws.
//
// tint      its colour
// params.x  how far through it is, 0..1
// params.y  a number of its own
// params.z  how much fire: 0 a clean ring, 1 a ship coming apart
// params.w  how much rubble, 0..1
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
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let t = clamp(input.params.x, 0.0, 1.0);
    let seed = input.params.y;
    let r = length(q);
    let a = atan2(q.y, q.x);
    let out = 1.0 - pow(1.0 - t, 3.0);
    let gone = 1.0 - t;

    // The front, thinning as it goes.
    let at = 0.10 + out * 0.78;
    let thick = 0.02 + gone * gone * 0.11;
    let ring = smoothstep(thick, 0.0, abs(r - at)) * gone;
    var light = ring * 1.1 + smoothstep(at, at - 0.5, r) * 0.0;

    // The fire inside it.
    let n = vnoise(q * 5.0 + seed) * 0.6 + vnoise(q * 11.0 - seed + t * 2.0) * 0.4;
    let ball = smoothstep(0.62 * out + 0.10, 0.0, r + (n - 0.5) * 0.45) * smoothstep(1.0, 0.25, t + n * 0.35);
    let fire = ball * input.params.z;

    // Shards along their own spokes.
    let spokes = 13.0;
    let lane = floor((a / 6.2831853 + 0.5) * spokes);
    let pick = hash21(vec2<f32>(lane, floor(seed * 7.0)));
    let off = (fract((a / 6.2831853 + 0.5) * spokes) - 0.5) * 6.2831853 / spokes * r;
    let far = out * (0.35 + pick * 0.62);
    let shard = smoothstep(0.018 + gone * 0.02, 0.0, abs(off + (pick - 0.5) * 0.12)) * smoothstep(0.16 * gone + 0.03, 0.0, abs(r - far)) * gone * input.params.w;

    let white = clamp(fire * 1.5 * (1.0 - t * 1.6) + shard * 0.7 + smoothstep(0.22, 0.0, t) * smoothstep(0.55, 0.0, r) * (0.35 + input.params.z * 0.65), 0.0, 1.0);
    let alpha = clamp(ring * 0.95 + fire * 1.1 + shard + white * 0.8, 0.0, 1.0) * smoothstep(1.0, 0.92, r);
    let smoke = mix(input.color.rgb, input.color.rgb * 0.22, smoothstep(0.35, 0.95, t) * fire);
    return vec4<f32>(mix(smoke, vec3<f32>(1.0, 0.97, 0.90), white), alpha * input.color.a);
}
