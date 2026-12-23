// A place in the sector that does something: a gravity well bends what flies
// through it, a null field stops a ship's guns.
//
// params.x  1 gravity, 2 null
// params.y  a number of its own
// params.z  1 while the ship is caught in it
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let q = vec2<f32>(input.local_uv.x - 0.5, 0.5 - input.local_uv.y) * 2.0;
    let r = length(q);
    let t = input.time + input.params.y;
    let a = atan2(q.y, q.x);
    let tone = input.color.rgb;
    let w = fwidth(r) * 1.3;
    var light = 0.0;
    var dark = 0.0;
    if input.params.x < 1.5 {
        // Rings falling inward, and a dark place they fall to.
        let fall = fract(r * 3.0 + t * 0.35);
        light = pow(fall, 7.0) * 0.55 * smoothstep(0.12, 0.4, r);
        let arms = pow(0.5 + 0.5 * sin(a * 3.0 + 3.2 / (r + 0.18) + t * 1.4), 3.0);
        light += arms * smoothstep(1.0, 0.15, r) * 0.38;
        light += exp(-abs(r - 0.17) * 34.0) * 0.9;
        dark = smoothstep(0.17, 0.14, r);
        light *= 1.0 - dark;
    } else {
        // Dead air: a slow raster that eats signal.
        let bar = step(0.55, fract((q.x + q.y) * 7.0 - t * 0.5));
        light = bar * 0.12 + 0.03;
        let teeth = step(0.42, fract(a * 18.0 / 6.2831853 + t * 0.12));
        light += smoothstep(0.03 + w, 0.03, abs(r - 0.93)) * teeth * 0.95;
        light += input.params.z * (0.10 + bar * 0.18);
    }
    light *= smoothstep(1.0, 1.0 - w * 3.0 - 0.02, r);
    let rim = smoothstep(0.012 + w, 0.012, abs(r - 0.965)) * 0.55 * step(input.params.x, 1.5);
    let alpha = clamp(max(light + rim, dark * 0.92), 0.0, 1.0);
    return vec4<f32>(mix(tone, vec3<f32>(0.0), dark), alpha * input.color.a);
}
