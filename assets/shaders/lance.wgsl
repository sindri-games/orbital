// A line of light: a warning first, then the thing it warned of. Runs along x.
//
// tint      its colour; alpha how strong it is
// params.x  0 while it is a warning, 1 once it is live
// params.y  how many times longer than wide it is
// params.z  1 for a wall of heat along an edge rather than a line
fn hash11(p: f32) -> f32 { return fract(sin(p * 91.345) * 47453.545); }
fn sprite_shader(input: SpriteShaderInput) -> vec4<f32> {
    let x = input.local_uv.x * input.params.y;
    let y = (0.5 - input.local_uv.y) * 2.0;
    let t = input.time;
    let tone = input.color.rgb;
    if input.params.z > 0.5 {
        // Tongues reaching in from the edge at y = 1.
        let lick = 0.35 + 0.30 * sin(x * 3.1 + t * 2.3) * sin(x * 1.3 - t * 1.7) + 0.16 * sin(x * 9.0 - t * 6.0);
        let heat = smoothstep(-1.0 + lick, 1.0, y);
        let line = smoothstep(0.05, 0.0, abs(y + 0.94)) * step(0.35, fract(x * 1.5 - t * 0.6));
        let c = mix(tone, vec3<f32>(1.0, 0.86, 0.45), heat * heat * heat);
        return vec4<f32>(c, clamp(heat * 0.62 + line * 0.7, 0.0, 1.0) * input.color.a);
    }
    if input.params.x < 0.5 {
        let dash = step(0.45, fract(x * 0.22 - t * 1.6));
        let hair = smoothstep(0.22, 0.05, abs(y));
        let rails = smoothstep(0.16, 0.04, abs(abs(y) - 0.78)) * 0.55;
        return vec4<f32>(mix(tone, vec3<f32>(1.0), hair * 0.4), (hair * (0.35 + dash * 0.6) + rails) * input.color.a);
    }
    let n = hash11(floor(x * 5.0) + floor(t * 40.0)) * 0.10;
    let core = smoothstep(0.34 + n, 0.10, abs(y));
    let body = exp(-abs(y) * 2.6) * smoothstep(1.0, 0.7, abs(y));
    let run = 0.85 + 0.15 * sin(x * 2.4 - t * 46.0);
    return vec4<f32>(mix(tone, vec3<f32>(1.0, 0.98, 0.94), core), clamp(body * run + core, 0.0, 1.0) * input.color.a);
}
