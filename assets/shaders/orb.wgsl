// A hostile round. Nothing else on the field looks like one: a white heart, a
// saturated band, and a dark edge that holds against any sky.
//
// tint      the band's colour
// params.x  a number of its own
// params.y  how fast it is closing, 0..1, which draws it out along +x
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    var q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let t = input.time * 9.0 + input.params.x;
    let tail = max(-q.x, 0.0);
    let d = length(vec2<f32>(q.x * mix(1.0, 0.62, step(q.x, 0.0)), q.y * (1.0 + tail * 0.7)));
    let r = 0.36 + 0.025 * sin(t);
    let core = smoothstep(r * 0.62, r * 0.36, d);
    let band = smoothstep(r + 0.03, r - 0.02, d);
    let ink = smoothstep(r + 0.16, r + 0.04, d);
    let glow = exp(-max(d - r, 0.0) * 5.0) * 0.55;
    var c = mix(vec3<f32>(0.03, 0.0, 0.01), input.color.rgb, band);
    c = mix(c, vec3<f32>(1.0, 0.95, 0.90), core);
    let a = max(ink * 0.85, max(band, glow * 0.7));
    c = mix(input.color.rgb, c, max(ink, band));
    return vec4<f32>(c, a * input.color.a * smoothstep(1.0, 0.85, d));
}
