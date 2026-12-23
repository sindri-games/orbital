// A mine, theirs or ours: a caged charge that ticks faster as it means it.
//
// params.x  urgency, 0 asleep to 1 about to go
// params.y  a number of its own
// params.z  how far the blast will reach, in half-widths of this quad; 0 hides it
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let r = length(q);
    let a = atan2(q.y, q.x);
    let u = clamp(input.params.x, 0.0, 1.0);
    let t = input.time * (2.0 + u * 14.0) + input.params.y;
    let beat = pow(0.5 + 0.5 * sin(t), 2.0);
    let size = 0.20;
    let teeth = size + 0.035 * smoothstep(0.2, 0.9, cos(a * 6.0));
    let d = r - teeth;
    let aa = max(fwidth(r), 0.002);
    let inside = smoothstep(aa, -aa, d);
    var c = input.color.rgb * (0.16 + 0.2 * smoothstep(-0.08, 0.0, d));
    c = mix(c, mix(input.color.rgb, vec3<f32>(1.0), 0.5), smoothstep(aa * 3.0, aa, abs(d + aa * 2.0)));
    c = mix(c, mix(input.color.rgb, vec3<f32>(1.0), 0.7), smoothstep(0.10, 0.06, r) * (0.35 + 0.65 * beat));
    var glow = exp(-max(d, 0.0) * 11.0) * (0.25 + u * beat * 0.7);
    let cage = smoothstep(aa * 2.2, 0.0, abs(r - 0.32)) * smoothstep(-0.1, 0.1, sin(a * 3.0 + input.time * 1.4));
    glow += cage * 0.7;
    let reach = input.params.z;
    if reach > 0.0 {
        let line = smoothstep(aa * 2.0, 0.0, abs(r - reach)) * step(0.4, fract(a * 14.0 / 6.2831853 + input.time * 0.15));
        glow += line * (0.25 + 0.65 * u) + smoothstep(reach, 0.0, r) * u * 0.14 * beat;
    }
    let alpha = clamp(max(inside, glow), 0.0, 1.0);
    return vec4<f32>(mix(input.color.rgb, c, inside), alpha * input.color.a);
}
