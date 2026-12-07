# DPM design

Dynamic Procedural Movement makes Last Haul's character a physical body: input requests force, and momentum, load, ground and condition decide what happens.

## Implemented rules

- **Momentum carries over.** Slides, jumps, dives and vaults start from current velocity and pass what remains to the next movement.
- **Direction matters.** Sprinting works in any direction. Forward is fastest (5.6 m/s), lateral is 82% and backward is 62%.
- **Turning takes grip.** Velocity bends toward the new direction. Speed, load and surface reduce how quickly it can bend.
- **Input stays immediate.** The camera never waits for the body. Jump buffering (0.12 s) and coyote time (0.1 s) absorb small timing misses.
- **Most failures are explained.** Blocked climbs, overloaded jumps, and dives prevented by load or exhaustion show a notice. A jump refused for low stamina is currently silent.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move in any direction |
| Shift | Sprint |
| C or Ctrl (hold) | Crouch. While running, slide |
| Z | Toggle prone |
| Space | Jump. Near a ledge, vault or mantle |
| B | Dive in the movement direction. With S, a defensive fall |
| H | Switch first and third person |
| F4 | DPM debug overlay |

## Movement actions

- **Slide:** needs 4.3 m/s. Steerable within limits, accelerated by downhill slopes, and slowed by the surface.
- **Dive:** adds to run speed, lands prone and continues as a belly slide. Hard dive landings injure sooner than ordinary falls.
- **Vault:** crosses thin obstacles and keeps most forward speed.
- **Mantle:** climbs onto surfaces up to 2.05 m, or 1.1 m while carrying bulky salvage.
- **Recovery:** a hard landing reduces speed briefly. It is caused only by impact speed and is never random.
- **Stagger:** a heavy blow can knock the body off balance. Mass, balance and HELIX resist it.

## Balance

Real acceleration tips the body on a damped spring. Stance, center of mass, load, injuries and temperature decide how much it can tolerate. Low balance reduces turning grip.

## Limb injuries

Seven regions (both legs, arms and shoulders, plus torso) each hold a severity. Regions become injured at 30% and crippled at 70%.

| Region | Effect |
| --- | --- |
| Leg | Slower, weaker jump, worse balance, limp. A crippled leg prevents sprinting |
| Arm | More weapon sway. A crippled arm limits climbing to 1.1 m, and two limit it to 0.75 m |
| Shoulder | More sway and a sagging weapon |
| Torso | Worse handling and balance, higher sprint cost |

Hits land by real height and side. Hard falls hurt the legs, and hard dive landings hurt the torso and shoulders. Bandages ease injuries slightly and trauma kits treat them. Time between raids reduces them, the settlement's medical station clears them, and death resets them.
