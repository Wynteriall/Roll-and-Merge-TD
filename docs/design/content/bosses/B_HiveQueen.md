# B_HiveQueen — Brood Matriarch

**Status:** Draft

## Identity

- **Working ID:** `B_HiveQueen`
- **Display Name:** Brood Matriarch *(working)*
- **Slot:** Chapter Boss (wave 10)
- **Chapter Trait:** Swarm

## Stats

- **HP Formula:** `Med–High` Swarm Boss curve × chapter/mode multiplier
- **Speed · Shield:** `Slow` · `Med` **Tether Shield** *(active while Hive Guards live; takes bonus EMP even while tethered, and collapses instantly when Guards die)*
- **Timer (seconds):** `60s` *(lethal on expiry)*
- **Mob Cap Weight:** `0` *(spawned adds count `1` each toward the 60-mob Overflow Cap)*

## Mechanics

- **Phase 1 (`100%–50%` HP — Hive Guard Tether):** Every `12s`, summons a ring of **`MOB_Broodling` + `MOB_Pod` Hive Guards** around itself and raises a pulsing **Tether Shield** (heavy damage reduction + Shield barrier) linked via glowing beams to its Guards. Clearing the Hive Guards immediately shatters the Tether Shield and exposes `B_HiveQueen` to full DPS.
- **Phase 2 (`<50%` HP — Hatchery Frenzy):** Shortens hatch intervals and injects extra `MOB_Broodling` bursts between tether cycles, threatening the `60`-mob Overflow Countdown if Splash/Burn clear falls behind.
- **Telegraph:** Crown mandibles flare + loud hive shriek `1.5s` before spawning Guards; bright energy tether beams connect `B_HiveQueen` to every active Hive Guard so target priority is unmistakable on mobile.
- **Announcement Text:** *"SWARM CHAPTER: Brood Matriarch — shielded by summoned Hive Guards. Draft Splash AoE & Burn!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E5_Thermite` (`L1_Goliath`, `L4_Helios`, `L5_Caustic`, `L6_Zero`, plus foundational `C4_Scatter`, `R5_DroneOp`)
- [x] At least one Class Active counter: `Broker`
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Match Gold + Dice + Defender-only Post-Boss Draft (Co-op) or Chapter Clear rewards (Mothership Breach).
- **Fail Result:** Run ends immediately when Boss timer expires (or if summoned adds trigger a `10s` Overflow Countdown expiry).
- **Hell Mode Pairing:** Pairs cleanly with `Colossus` (tankier Guards), `Blitz` (fast rushing Guards), or `Disruptor` (locks Splash tiles mid-hatch) under `MOD_DualTrait`.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Crowned blocky alien queen with translucent glowing egg-abdomen and pulsing energy tether beams to summoned Guards; choral-insectoid boss theme.

## Balance Notes

- Boss-summoned adds drop `0` Match Gold to prevent intentional boss stalling; `E5_Thermite` Burn death-spread and `L4_Helios` chains melt Hive Guards cleanly.
