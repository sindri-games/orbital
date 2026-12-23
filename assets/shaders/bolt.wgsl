// A friendly round: hot at the head, drawn out behind. Flies along +x.
//
// tint      its colour
// params.x  style: 0 plain, 1 prism, 2 nova, 3 arc, 4 homing
// params.y  a number of its own
// params.z  critical, 0..1
// params.w  1 when it is a companion: a gem that turns rather than a bolt
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let t = input.time + input.params.y;
    var tone = input.color.rgb;
    tone = mix(tone, vec3<f32>(1.0, 0.80, 0.24), input.params.z);
    var heat = 0.0;
    var light = 0.0;
    if input.params.w > 0.5 {
        let d = abs(q.x) + abs(q.y) * 1.0;
        heat = smoothstep(0.34, 0.12, d);
        light = exp(-max(d - 0.20, 0.0) * 6.0) * 0.8 + smoothstep(0.05, 0.0, abs(d - 0.40)) * 0.6;
        light *= 0.85 + 0.15 * sin(t * 8.0);
    } else {
        let head = q - vec2<f32>(0.52, 0.0);
        let behind = max(-head.x, 0.0);
        let ahead = max(head.x, 0.0);
        var wobble = 0.0;
        if input.params.x > 2.5 && input.params.x < 3.5 { wobble = sin(q.x * 16.0 - t * 40.0) * 0.14 * behind; }
        let width = 0.20 * (1.0 - behind * 0.50);
        let d = length(vec2<f32>(ahead * 1.0 + behind * 0.10, (q.y - wobble) / max(width, 0.02) * 0.20));
        heat = smoothstep(0.17, 0.05, d);
        light = exp(-d * 8.5) * 1.15;
        if input.params.x > 1.5 && input.params.x < 2.5 { light += 0.35 * smoothstep(0.05, 0.0, abs(length(head) - 0.26 - 0.03 * sin(t * 20.0))); }
        light *= smoothstep(1.0, 0.7, length(q));
    }
    let c = mix(tone * light, vec3<f32>(1.0), heat * 0.9);
    let a = clamp(max(light, heat), 0.0, 1.0) * smoothstep(1.0, 0.8, max(abs(q.x), abs(q.y)));
    return vec4<f32>(mix(tone, c, clamp(heat + 0.3, 0.0, 1.0)), a * input.color.a);
}
