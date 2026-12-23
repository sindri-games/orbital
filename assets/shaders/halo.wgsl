// The ship's own instruments, worn round it so the eyes never leave the fight.
//
// tint      the hull's colour; alpha fades the lot
// params.x  hull integrity, 0..1: the inner arc along the bottom
// params.y  surge charge, 0..1: the outer arc; at 1 it closes and turns
// params.z  burst charge, 0..1: two ticks at the sides
// params.w  impact, 0..1: the shield taking a hit
fn arc(a: f32, half_open: f32, amount: f32) -> f32 {
    // Bottom centred: a runs -pi..pi from straight down.
    let from_left = (a + half_open) / (2.0 * half_open);
    return step(0.0, from_left) * step(from_left, clamp(amount, 0.0, 1.0));
}
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let r = length(q);
    let w = fwidth(r) * 1.2;
    let a = atan2(q.x, -q.y);
    let hp = input.params.x;
    let warm = mix(vec3<f32>(1.0, 0.16, 0.20), vec3<f32>(0.72, 0.98, 0.92), smoothstep(0.22, 0.55, hp));
    let low = 0.62 + 0.38 * sin(input.time * 9.0);
    let urgent = mix(low, 1.0, step(0.34, hp));
    let gaps = smoothstep(0.03, 0.06, abs(fract((a + 0.95) / 0.38) - 0.5) - 0.0) ;
    var c = vec3<f32>(0.0);
    let hull_band = smoothstep(0.020 + w, 0.020, abs(r - 0.66));
    let open = step(abs(a), 0.95);
    c += warm * hull_band * open * (0.13 + arc(a, 0.95, hp) * 0.85 * urgent) * mix(0.5, 1.0, gaps);

    let gold = vec3<f32>(1.0, 0.70, 0.22);
    let full = step(0.999, input.params.y);
    let surge_band = smoothstep(0.013 + w, 0.013, abs(r - 0.80));
    let reach = arc(a, 0.95, input.params.y);
    let turning = 0.45 + 0.55 * smoothstep(0.0, 0.4, sin(a * 3.0 + input.time * 5.0));
    c += gold * surge_band * mix(open * (0.09 + reach * 0.85), turning * 1.1, full);

    let sides = smoothstep(0.24, 0.20, abs(abs(a) - 1.5708)) ;
    let ready = step(0.999, input.params.z);
    let filled = step(abs(abs(a) - 1.5708) / 0.22, input.params.z);
    c += input.color.rgb * smoothstep(0.014 + w, 0.014, abs(r - 0.66)) * sides * (0.10 + filled * mix(0.35, 0.9, ready));

    let hit = input.params.w;
    let hexes = abs(sin(q.x * 22.0) * sin(q.y * 22.0 + q.x * 11.0));
    c += mix(input.color.rgb, vec3<f32>(1.0), 0.5) * hit * (smoothstep(0.30, 0.0, abs(r - 0.62)) * (0.25 + hexes * 0.45));
    c += input.color.rgb * smoothstep(0.62, 0.30, r) * 0.035;
    let alpha = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0);
    return vec4<f32>(c / max(alpha, 0.001), alpha * input.color.a);
}
