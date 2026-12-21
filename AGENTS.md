# Orbital Last Stand

Sindri's forcing function: a complete space survival game built only through
the editor and Decay, whose job is to find what the engine, editor and language
cannot do yet. Read README.md for how to play and run it, `docs/release.md` for
this edition's design and acceptance, and `docs/original-plan.md` for the
earlier plan it replaced.

- All gameplay lives in Decay, data in profiles, reusable objects in prefabs and
  the interface in Weave, all in `assets/`. The Rust crate is only the headless
  harness and the capture tool, and holds no game rules.
- The mine blast is baked by the engine's isometric baker from
  `assets/textures/detonation.isobake`; change the recipe and re-bake rather
  than editing the sheet.
- Build against the engine commit in `.sindri-engine`. Move it only with
  `python3 tools/pin_engine.py <commit>`, which updates Cargo.toml too.
- Before pushing, run `cargo test`, and with the engine's tools at the pinned
  commit, `decay-lsp --check .`, `sindri project check .` and the baker check
  (see README.md).
- For engine behaviour, Decay and the scene format, read the engine's
  `AGENTS.md`, `docs/scripting.md` and `decay/LANGUAGE.md` at the pinned commit.
- Every gap Orbital hits is closed in vardirhq/sindri-engine as a general
  capability, never shaped around this game. Then move the pin.
