# B_Raptor — Hyper-Vanguard Mantis

**Status:** Draft

## Identity

- **Working ID:** `B_Raptor`
- **Display Name:** Hyper-Vanguard Mantis *(working)*
- **Slot:** Chapter Boss (wave 10)
- **Chapter Trait:** Blitz

## Stats

- **HP Formula:** `Med–High` Blitz Boss curve × chapter/mode multiplier *(lower raw HP than `B_Titan`, balanced around high speed)*
- **Speed · Shield:** `Very High` · `Light` (`~15%` EHP; takes bonus **EMP** damage)
- **Timer (seconds):** `55s–60s` *(lethal on expiry)*
- **Mob Cap Weight:** `0` *(solo-spawn timed boss)*

## Mechanics

- **Phase 1 (`100%–50%` HP — Telegraphed Sprint):** Rapidly loops the track, punishing narrow kill zones. Every `9s`, enters a `1.5s` crouch wind-up → `2.5s` **Hyper Sprint**. **Interrupting the wind-up with `Stun` or `Freeze` cancels the sprint and briefly Staggers `B_Raptor` (taking bonus damage for `2s`)!**
- **Phase 2 (`<50%` HP — Afterburner Momentum):** Ignites twin thruster rings and builds **Momentum stacks** while moving continuously (ramping move speed over `4s`). **Any hard Control (`Stun`, `Freeze`, `Root`, or `Tactician` Knockback) immediately resets Momentum stacks to `0`**, rewarding steady Control uptime on a solo boss.
- **Telegraph:** `1.5s` crouching thruster flare + targeting chevron ahead of it before Sprint; stacking glowing rings around its thorax show current Phase 2 Momentum.
- **Announcement Text:** *"BLITZ CHAPTER: Hyper-Vanguard Mantis — extreme speed & dashes. Draft Control (`Chill/Freeze`, `Stun`, `Root`)!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E6_Impact` (`L6_Zero`, plus foundational `C6_Coolant`, `R6_Arc`)
- [x] At least one Class Active counter: `Tactician`
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Match Gold + Dice + Defender-only Post-Boss Draft (Co-op) or Chapter Clear rewards (Mothership Breach).
- **Fail Result:** Run ends immediately when Boss timer expires.
- **Hell Mode Pairing:** Pairs cleanly with `Colossus` (armored speed demon), `Disruptor` (locks control tiles to let Momentum stack), or `Swarm` (adds spawn during sprints) under `MOD_DualTrait`.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Razor-clawed blocky cyber-mantis with ember-cyan jet wings; dramatic sonic-boom dash VFX, glowing Momentum stack rings, and fast synth-percussion boss loop.

## Balance Notes

- Phase 2 **Afterburner Momentum** is 100% solo-viable (no wasted add-buff mechanic on solo Wave 10 spawns) and gives `Root`/`Stun`/`Freeze` and `Tactician` Knockback huge, readable impact.
