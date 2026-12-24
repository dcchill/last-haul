# Franklin emergency release study

The [private rehearsal](../../../../tools/architecture/puas/power_trial.py) copies two imported tenancies, rebuilds navigation in the copy and runs ordinary player controls with an isolated user directory. Run `python -m tools.architecture.puas.power_trial` to repeat it. It leaves the installed Franklin shop, Juniper Lunch and their credentials unchanged.

The shop repairs generators. The proposed alternative uses one of the game's existing Valley generator meshes outside the sealed service shutter. The [binding](../../../../tools/architecture/puas/power_source.gd) links the solid body to an ordinary `backup_power` machine in the shop's circuit. The reader has its own low-voltage supply. Its second command requires continuous local power until dispatch finishes. FIELD OS checks range and availability throughout. The control changes only the latch. Starting the machine uses the normal 1.5 s hold, consumes fuel, adds heat and emits a machinery stimulus. The neighbouring restaurant and grid receive no backup power.

An initial placement fitted the street terrain but overlapped the top of the shutter apron by 51.8 mm. Moving the housing 590 mm outward and fitting its pitch to the measured grade brought all 15 contacts within 18.5 mm of the in-game surface. This is a **headless test placement**. A detailed support fit, cable routing, labels, weathering, matched views and accessible clearance along the pavement still require review before adoption.

| Walk | Distance | Checks | Result |
| --- | ---: | ---: | --- |
| [Emergency release](backup/backup.txt) | 139.52 m | 243 | Both commands refused while idle. An injected cut-out interrupted dispatch. A manual restart allowed release without a pass. Switching off preserved the release. |
| [Exhausted fuel](backup/exhausted.txt) | 152.18 m | 214 | An accelerated fuel tick during dispatch interrupted the command. The door stayed locked until the player returned with a real Juniper pass. |
| [Ordinary pass](backup/credential.txt) | 140.48 m | 160 | With the generator unused, the player obtained the same pass, sent Release and opened the door by hand. |

The [fault test](../../../../tools/architecture/puas/power_switch.gd) injects only the cut-out or final fuel tick. All routes include the real stairs, both plans, three searches in each camera mode, a closed door on departure, extraction and private profile reload. All three recovered the same two stacks. The emergency route creates no credential. The Franklin practice assignment still requires the Juniper pass and was outside this rehearsal. Audio playback and a production economy remain untested.
