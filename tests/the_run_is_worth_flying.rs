//! What a run is made of beyond shooting: the chain, near misses, the surge,
//! caches and formations; and what a pilot keeps between runs: contracts,
//! refits, threat tiers and overtime.
use orbital_baked::Run;
use sindri_core::{EntityId, SaveValue};
use sindri_platform::{Key, MemorySaves};

const STEP: f32 = 1.0 / 60.0;

fn settle(run: &mut Run, frames: usize) {
    for _ in 0..frames {
        let notes = run.step(STEP);
        assert!(notes.is_empty(), "{notes:#?}");
    }
}

fn opened_with(saves: &[(&str, f64)]) -> Run {
    let mut run = Run::open().unwrap();
    settle(&mut run, 6);
    let mut document = run.session.saves().to_document();
    for (key, value) in saves {
        document
            .values
            .insert((*key).to_owned(), SaveValue::Number(*value));
    }
    run.session
        .keep_saves_in(Box::new(MemorySaves::holding(document)));
    run
}

fn playing_with(saves: &[(&str, f64)]) -> Run {
    let mut run = opened_with(saves);
    run.click("TitleStart");
    settle(&mut run, 4);
    assert_eq!(run.board("run_state"), 1.0);
    run
}

fn playing() -> Run {
    playing_with(&[])
}

/// Flies on with the hull kept whole and no modules offered.
fn cruise(run: &mut Run, frames: usize) {
    for _ in 0..frames {
        run.set_board("hp", 5.0);
        run.set_board("next_level", 99_999.0);
        settle(run, 1);
    }
}

fn place(run: &mut Run, entity: EntityId, x: f32, y: f32) {
    let data = run.world.get_mut(entity).unwrap();
    let transform = data.transform_3d.as_mut().unwrap();
    transform.position[0] = x;
    transform.position[1] = y;
}

fn stored(run: &Run, key: &str) -> f64 {
    run.session.saves().number(key, 0.0)
}

#[test]
fn kills_build_a_chain_that_pays_and_a_pause_does_not_cost_it() {
    let mut run = playing();
    for _ in 0..60 * 40 {
        cruise(&mut run, 1);
        if run.board("chain") >= 12.0 {
            break;
        }
    }
    assert!(run.board("chain") >= 12.0, "the guns alone reach a tier");
    assert!(run.board("chain_mult") > 1.0);
    assert!(run.board("surge") > 0.0, "kills charge the surge");

    let left = run.board("chain_left");
    run.set_board("run_state", 3.0);
    settle(&mut run, 240);
    assert_eq!(run.board("chain_left"), left, "a pause holds the chain");

    let best = run.board("chain_best");
    run.set_board("run_state", 1.0);
    run.set_board("chain_left", STEP);
    settle(&mut run, 3);
    assert!(run.board("chain") <= 2.0, "running out loses it");
    assert!(run.board("chain_mult") <= 1.0);
    assert!(run.board("chain_best") >= best, "the best is kept");
}

#[test]
fn a_surge_is_spent_once_and_only_when_full() {
    for ship in 0..4u8 {
        let mut run = playing();
        run.set_board("ship", f32::from(ship));
        run.set_board("surge", 0.5);
        run.hold(Key::Space);
        settle(&mut run, 3);
        run.let_go(Key::Space);
        assert_eq!(run.board("surges_used"), 0.0, "half a surge is none");

        run.set_board("surge", 1.0);
        settle(&mut run, 2);
        run.hold(Key::Space);
        settle(&mut run, 2);
        run.let_go(Key::Space);
        assert_eq!(run.board("surges_used"), 1.0, "ship {ship}");
        for _ in 0..60 * 8 {
            cruise(&mut run, 1);
            if run.board("ultimate_left") <= 0.0 {
                break;
            }
        }
        assert_eq!(run.board("ultimate_left"), 0.0, "ship {ship} ends it");
        assert!(run.board("surge") < 1.0, "ship {ship} has spent it");
    }
}

#[test]
fn the_moment_frozen_by_a_big_hit_always_lets_go() {
    let mut run = playing();
    run.set_board("surge", 1.0);
    settle(&mut run, 2);
    run.hold(Key::Space);
    let mut frozen = 0;
    for _ in 0..60 {
        cruise(&mut run, 1);
        frozen += i32::from(run.board("run_state") == 5.0);
    }
    run.let_go(Key::Space);
    assert!(frozen > 0, "a surge stops the clock for a beat");
    assert!(frozen < 20, "and only for a beat: {frozen} frames");
    assert_eq!(run.board("run_state"), 1.0);
}

#[test]
fn a_shot_that_just_misses_is_a_graze_and_counts_once() {
    let mut run = playing();
    let mut grazed = false;
    run.set_board("skip_to", 200.0);
    for _ in 0..60 * 45 {
        cruise(&mut run, 1);
        // Put one passing round just beside the ship and leave it to go by.
        let before = run.board("grazes");
        let ship = run.find("Player").unwrap();
        let at = run.world.get(ship).unwrap().transform_3d.unwrap().position;
        let Some(shot) = run.tagged("hostile_shot").first().copied() else {
            continue;
        };
        let scripted = run
            .world
            .get(shot)
            .unwrap()
            .components
            .get("sindri.script")
            .is_some_and(|script| script["script"] == "HostileShot");
        if !scripted {
            continue;
        }
        place(&mut run, shot, at[0] + 0.45, at[1] + 0.45);
        cruise(&mut run, 6);
        if run.board("grazes") > before {
            grazed = true;
            break;
        }
    }
    assert!(grazed, "a near miss is noticed");
}

#[test]
fn hostiles_also_arrive_in_formation() {
    let mut run = playing();
    let mut most = 0;
    let mut before = run.count("enemy");
    for _ in 0..60 * 30 {
        cruise(&mut run, 1);
        let now = run.count("enemy");
        most = most.max(now.saturating_sub(before));
        before = now;
    }
    assert!(most >= 5, "at most {most} arrived together");
}

#[test]
fn a_cache_is_worth_a_whole_module() {
    let mut run = playing();
    // Away from the ship, which would otherwise have it before it is seen.
    run.set_board("cache_x", 6.0);
    run.set_board("cache_y", 3.0);
    run.set_board("cache_owed", 1.0);
    settle(&mut run, 3);
    let caches = run
        .world
        .entities()
        .filter(|(_, data)| {
            data.components
                .get("sindri.script")
                .is_some_and(|script| script["script"] == "Powerup")
        })
        .map(|(entity, _)| entity)
        .collect::<Vec<_>>();
    assert_eq!(caches.len(), 1, "one owed, one sent");
    assert_eq!(run.board("cache_owed"), 0.0);
    let ship = run.find("Player").unwrap();
    let at = run.world.get(ship).unwrap().transform_3d.unwrap().position;
    let level = run.board("level");
    place(&mut run, caches[0], at[0], at[1]);
    settle(&mut run, 20);
    assert!(run.board("level") > level, "it opens on a module draw");
    assert_eq!(run.board("run_state"), 2.0);
}

#[test]
fn no_draw_offers_the_same_module_twice() {
    let mut run = playing();
    for _ in 0..40 {
        run.set_board("run_state", 2.0);
        settle(&mut run, 3);
        let offers = ["offer_0", "offer_1", "offer_2"].map(|slot| run.board(slot));
        assert!(
            offers[0] != offers[1] && offers[1] != offers[2] && offers[0] != offers[2],
            "{offers:?}"
        );
        run.set_board("run_state", 1.0);
        settle(&mut run, 2);
    }
}

#[test]
fn a_contract_pays_once_and_the_next_waits_for_the_next_sortie() {
    let mut run = playing_with(&[("credits", 0.0)]);
    run.set_board("kills", 130.0);
    settle(&mut run, 40);
    assert_eq!(stored(&run, "credits"), 40.0, "THIN THE HERD pays 40");
    assert_eq!(stored(&run, "contracts_done"), 1.0);
    assert_eq!(stored(&run, "contract_0"), 3.0, "the next one is drawn");
    run.set_board("kills", 9_000.0);
    settle(&mut run, 60);
    assert_eq!(stored(&run, "contracts_done"), 1.0, "but not started yet");
}

#[test]
fn refits_cost_salvage_and_are_there_on_the_next_sortie() {
    let plain = playing();
    let hull = plain.board("max_hp");
    let refitted = playing_with(&[("refit_0", 2.0), ("refit_4", 2.0), ("refit_3", 2.0)]);
    assert!(refitted.board("max_hp") > hull + 0.5, "plating is hull");
    assert!(refitted.board("surge") > 0.2, "a primer starts it charged");
    assert!(refitted.board("dash_wait") < plain.board("dash_wait"));

    let mut port = opened_with(&[("credits", 500.0)]);
    port.click("TitleHangar");
    settle(&mut port, 6);
    port.click("PortTab5");
    settle(&mut port, 6);
    port.click("Refit0");
    settle(&mut port, 6);
    assert_eq!(stored(&port, "refit_0"), 1.0);
    let left = stored(&port, "credits");
    assert!(left < 500.0, "it was paid for");

    let mut broke = opened_with(&[("credits", 1.0)]);
    broke.click("TitleHangar");
    settle(&mut broke, 6);
    broke.click("PortTab5");
    settle(&mut broke, 6);
    broke.click("Refit0");
    settle(&mut broke, 6);
    assert_eq!(stored(&broke, "refit_0"), 0.0);
    assert_eq!(stored(&broke, "credits"), 1.0);
}

/// Ends the sortie the way holding the corridor to the end does.
fn win(run: &mut Run) {
    run.set_board("skip_to", 598.0);
    for _ in 0..60 * 8 {
        cruise(run, 1);
        if run.board("run_state") == 4.0 {
            return;
        }
    }
    panic!("ten minutes did not end the run");
}

#[test]
fn a_win_on_veteran_opens_the_next_threat_and_overtime_pays_only_the_rest() {
    let mut run = playing_with(&[("difficulty", 2.0), ("credits", 0.0)]);
    run.set_board("run_difficulty", 2.0);
    win(&mut run);
    settle(&mut run, 10);
    assert_eq!(run.board("victory"), 1.0);
    assert_eq!(stored(&run, "threat_open"), 1.0);
    assert_eq!(stored(&run, "victories"), 1.0);
    let seconds = stored(&run, "career_seconds");
    let first = run.board("credits_earned");
    assert!(first > 0.0);

    run.click("ResultHold");
    settle(&mut run, 6);
    assert_eq!(run.board("run_state"), 1.0, "the run goes on");
    assert_eq!(run.board("overtime"), 1.0);
    cruise(&mut run, 120);
    run.set_board("hp", 0.0);
    settle(&mut run, 10);
    assert_eq!(run.board("run_state"), 4.0);
    assert!(
        run.board("credits_earned") < first * 0.5,
        "{} again after {first}",
        run.board("credits_earned")
    );
    assert!(stored(&run, "career_seconds") - seconds < 60.0);
    assert_eq!(stored(&run, "victories"), 1.0, "one win, not two");
}

#[test]
fn pilots_do_not_all_meet_the_same_first_boss() {
    let kinds: std::collections::BTreeSet<i32> = (0..8)
        .map(|runs| {
            let mut run = playing_with(&[("runs", f64::from(runs) * 3.0)]);
            run.set_board("skip_to", 41.0);
            for _ in 0..60 * 25 {
                cruise(&mut run, 1);
                if run.board("boss_hp") > 0.0 {
                    break;
                }
            }
            #[allow(clippy::cast_possible_truncation)]
            let kind = run.board("boss_kind") as i32;
            kind
        })
        .collect();
    assert!(kinds.len() >= 3, "only {kinds:?}");
}
