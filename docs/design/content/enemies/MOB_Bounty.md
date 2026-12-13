# MOB_Bounty — Supply Scarab

**Status:** Draft

## Identity

- **Working ID:** `MOB_Bounty`
- **Display Name:** Supply Scarab *(working)*
- **Category:** Bounty
- **Specialization:** Tank · Shielded *(light)*

## Stats

- **HP Formula\*:** Escalating Bounty-tier curve (`Bounty Tier 1 → N`) independent of normal wave filler
- **Speed\*:** `Med`
- **Shield:** `Light` (`~20%–30%` of total EHP; bonus **EMP** damage)
- **Mob Cap Weight:** `0` *(never triggers Overflow Countdown loss)*
- **Match Gold on Kill\*:** `0` base (uses Bounty payout below)
- **Bounty Fields (Bounty only):** `30s–45s` timer · escalating **Match Gold + Dice** payout (feeds `CH2` Bounty-Hunter kill stacks)

## Behavior

- **Ability:** Player-summoned via the Bounty button on demand; escapes harmlessly if timer expires (non-lethal, goes on cooldown)
- **Chapter Trait Variant:** `none` *(scales strictly off Bounty Tier + Match Intensity Curve)*

## Spawning

- **Waves:** Any wave when player triggers Bounty button (subject to Bounty cooldown)
- **Group Size · Spawn Interval\*:** `1` per activation

## Counters

- **Countered By:** Boss-priority targeters (`C2_Marksman`, `R2_Viper`, `E1_Siege`, `E2_Deadeye`, `E4_Orbital`, `L2_Barrage`, `L3_Cipher`), Broker Active

## Presentation

- **Model Notes · Death VFX · SFX:** Gold-plated alien cargo beetle with glowing Dice-crystal thorax; jackpot burst VFX + coin/dice shower SFX on kill.

## Balance Notes

- Mob Cap Weight `0` guarantees players never accidentally self-sabotage into Overflow Countdown by clicking Bounty during a busy wave.
