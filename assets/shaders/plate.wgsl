// A slab of armour, worn down in three steps. Its bright side faces +x.
//
// tint      its colour
// params.x  wear: 0 whole, 1 cracked, 2 failing
// params.y  flash, 0..1
// params.z  0 a shield plate, 1 a vertebra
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
fn slab(p: vec2<f32>, h: vec2<f32>, r: f32) -> f32 {
    let q = abs(p) - h + r;
    return length(max(q, vec2<f32>(0.0))) + min(max(q.x, q.y), 0.0) - r;
}
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let wear = input.params.x;
    var d: f32;
    if input.params.z > 0.5 {
        let spur = max(abs(q.x + 0.12 + abs(q.y) * 0.45) - 0.15 * (1.0 - abs(q.y)), abs(q.y) - 0.86);
        d = min(length(q * vec2<f32>(0.9, 1.1)) - 0.48, spur);
    } else {
        d = slab(q, vec2<f32>(0.52, 0.66), 0.16);
    }
    let crack = abs(vnoise(q * 3.6 + 5.0) - 0.5);
    let aa = max(fwidth(q.x), 0.002);
    let bite = (wear - 1.0) * 0.16 * step(1.5, wear) * vnoise(q * 5.0);
    let inside = smoothstep(aa, -aa, d + bite);
    let light = 0.45 + 0.55 * smoothstep(-0.7, 0.7, q.x);
    var c = input.color.rgb * (0.14 + 0.40 * smoothstep(-0.22, 0.0, d) * light);
    c += input.color.rgb * smoothstep(0.05, 0.0, abs(abs(q.y) - 0.26)) * 0.25 * (1.0 - input.params.z);
    c = mix(c, vec3<f32>(1.0, 0.45, 0.14), smoothstep(0.05 * wear, 0.0, crack) * step(0.5, wear));
    c = mix(c, mix(input.color.rgb, vec3<f32>(1.0), 0.5), smoothstep(aa * 3.0, aa, abs(d + aa * 1.5)));
    c = mix(c, vec3<f32>(1.0), input.params.y);
    let glow = exp(-max(d, 0.0) * 7.0) * 0.4 * smoothstep(1.0, 0.8, max(abs(q.x), abs(q.y)));
    return vec4<f32>(mix(input.color.rgb, c, inside), max(inside, glow) * input.color.a);
}
