// What gets picked up.
//
// params.x  0 a core, 1 repair, 2 pulse, 3 overdrive, 4 a cache
// params.y  a number of its own
// params.z  how rich it is, 0..1
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let t = input.time * 2.2 + input.params.y;
    let tone = input.color.rgb;
    let kind = i32(input.params.x + 0.5);
    let r = length(q);
    // Measured outside the branch, where browsers insist derivatives are taken.
    let d = abs(q.x) * 1.9 + abs(q.y) * 1.15 - 0.42;
    let aa = fwidth(d);
    if kind == 0 {
        // A cut stone turning on its long axis: its facets widen and close.
        let spin = cos(t);
        let inside = smoothstep(aa, -aa, d);
        let facet = smoothstep(-0.03, 0.03, q.x - spin * 0.22 * (1.0 - abs(q.y) * 2.4));
        let top = step(0.0, q.y);
        var c = tone * mix(0.42, 1.0, facet) * mix(0.72, 1.12, top);
        c = mix(c, vec3<f32>(1.0), smoothstep(aa * 3.0, 0.0, abs(d + aa)) * 0.55 + pow(max(sin(t * 0.7), 0.0), 24.0) * 0.8);
        let glint = max(0.0, 1.0 - abs(q.x) * 26.0) * max(0.0, 1.0 - abs(q.y) * 1.5) + max(0.0, 1.0 - abs(q.y) * 26.0) * max(0.0, 1.0 - abs(q.x) * 1.8);
        let glow = exp(-max(d, 0.0) * 4.2) * (0.38 + input.params.z * 0.4) + glint * pow(max(sin(t * 0.7), 0.0), 16.0) * 0.8;
        let a = max(inside, glow * smoothstep(1.0, 0.6, r));
        return vec4<f32>(mix(tone, c, inside), a * input.color.a);
    }
    // A capsule with its glyph.
    let pulse = 0.5 + 0.5 * sin(t * 2.0);
    let shell = abs(r - 0.52);
    let sweep = 0.4 + 0.6 * smoothstep(-0.2, 0.2, sin(atan2(q.y, q.x) * 3.0 + t * 1.5));
    var glyph = 0.0;
    if kind == 1 {
        glyph = max(smoothstep(0.10, 0.07, abs(q.x)) * step(abs(q.y), 0.28), smoothstep(0.10, 0.07, abs(q.y)) * step(abs(q.x), 0.28));
    } else if kind == 2 {
        glyph = smoothstep(0.05, 0.02, abs(r - 0.24)) + smoothstep(0.10, 0.06, r);
    } else if kind == 3 {
        let z = vec2<f32>(q.x + q.y * 0.35, q.y);
        glyph = max(smoothstep(0.08, 0.04, abs(z.x + 0.06)) * step(0.0, z.y) * step(z.y, 0.34), smoothstep(0.08, 0.04, abs(z.x - 0.06)) * step(-0.34, z.y) * step(z.y, 0.04));
    } else {
        glyph = smoothstep(0.03, 0.0, abs(q.x) + abs(q.y) - 0.24);
    }
    let light = smoothstep(0.07, 0.03, shell) * sweep + exp(-shell * 8.0) * 0.35 + smoothstep(0.52, 0.0, r) * (0.16 + 0.12 * pulse);
    let c = mix(tone, vec3<f32>(1.0), clamp(glyph, 0.0, 1.0));
    return vec4<f32>(c, clamp(light + glyph, 0.0, 1.0) * smoothstep(1.0, 0.8, r) * input.color.a);
}
