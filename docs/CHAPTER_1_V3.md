# Chapter I V3 — combat feel
- Press Space once for the Commander's Attack1 then Attack2. Each uses the four-frame supplied Tiny Swords sword sheet at 10 FPS. Each half lasts 0.4 seconds, with its own damage event 0.2 seconds into animation. Total original base damage 34 is unchanged (17 per successful strike). Either strike can miss if the target is outside reach.
- A hit spawns 12 gold/cream pixel sparks and a small expanding impact ring, automatically freed after 0.29 seconds.
- A living enemy is displaced by up to 16 pixels over 0.14 seconds in the direction away from the attacker; collisions limit displacement. A brief hit reaction interrupts its attack.
- Each actor now has an independent white flash material. Hit duration is 0.10 seconds and normal color automatically returns.
- Inspector tuning: chapter_commander.tscn has combo_enabled, attack_duration, attack_delay; chapter_actor.gd exposes knockback_distance, knockback_duration and flash_duration.
- Headless smoke test verifies both combo steps, each damage event, knockback, shader parameter, particle creation and cleanup and earlier Chapter I systems. Visual feel still needs playtesting in the editor.
- This update is a review prototype. Understand and rewrite AI-assisted logic before recruitment submission.
