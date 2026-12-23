// An asteroid: its own lump, its own craters, lit by the sector's sun.
//
// tint      the light on it
// params.x  a number of its own: its outline and its craters
// params.y  how broken it is, 0..1
// params.z  flash, 0..1
// params.w  how far it has turned, so the light stays where the sun is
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
fn height(p: vec2<f32>, seed: f32) -> f32 {
    let bulk = vnoise(p * 2.1 + seed) * 0.62 + vnoise(p * 5.3 - seed) * 0.26 + vnoise(p * 12.0 + seed * 2.0) * 0.10;
    return bulk;
}
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.5;
    let seed = input.params.x * 17.0;
    let r = length(q);
    let n = normalize(q + vec2<f32>(0.0001, 0.0));
    let edge = 0.80 + vnoise(n * 1.3 + seed) * 0.26 + vnoise(n * 3.4 + seed) * 0.08;
    let d = r - edge;
    let aa = max(fwidth(q.x) * 1.4, 0.002);
    let inside = smoothstep(aa, -aa, d);
    let e = 0.03;
    let h = height(q, seed);
    let slope = vec2<f32>(height(q + vec2<f32>(e, 0.0), seed) - h, height(q + vec2<f32>(0.0, e), seed) - h) / e;
    let dome = sqrt(max(1.0 - (r * r) / (edge * edge), 0.02));
    let normal = normalize(vec3<f32>(q / edge - slope * 0.42, dome));
    let c = cos(-input.params.w);
    let s = sin(-input.params.w);
    let light = normalize(vec3<f32>(0.75 * c - 0.62 * s, 0.75 * s + 0.62 * c, 0.42));
    let lit = max(dot(normal, light), 0.0);
    var body = vec3<f32>(0.055, 0.058, 0.070) * (0.5 + h) * 0.55 + (vec3<f32>(0.30, 0.29, 0.29) + input.color.rgb * 0.30) * lit * lit * (0.35 + h * 0.9);
    let rim = smoothstep(-0.13, 0.0, d) * pow(max(dot(n, light.xy), 0.0), 2.0);
    body += input.color.rgb * rim * 0.75;
    let crack = abs(vnoise(q * 3.0 + seed + 4.0) - 0.5);
    body += vec3<f32>(1.0, 0.42, 0.12) * smoothstep(0.05 * input.params.y, 0.0, crack) * step(0.25, input.params.y);
    body = mix(body, vec3<f32>(1.0), input.params.z * 0.7);
    let glow = exp(-max(d, 0.0) * 9.0) * 0.12;
    return vec4<f32>(mix(input.color.rgb, body, inside), max(inside, glow) * input.color.a);
}
