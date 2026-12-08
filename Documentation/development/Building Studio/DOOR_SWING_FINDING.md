# Shared door swing finding

The first controller run had an incorrect test yaw; that harness issue was corrected. Subsequent controller entry checks exposed the existing `Door.toggle` sign: a +X door rotated by positive Y extends toward -Z. The code selects positive Y for a player on -Z, so the leaf opens toward the player despite the comment saying away.

The isolated native export reproduces the push: after interacting from (3,0,-1), the player ends at (2.031521,0.000887,-0.47021), blocked between `Collision_wall_1` and the open AnimatableBody3D panel. The door hinge is (2.425,0,0), panel yaw is +95 degrees and the player radius is 0.32 m. This is an interaction issue, not justification to widen the opening or ignore the collision.

The one-line sign reversal in `evidence/door_swing_proposal.patch` was explicitly approved by the user ("Apply and test the shared door fix") and applied. It affects every interactive game door, including AI-forced doors. `test_collector.test_door_opens_away_from_either_approach` checks the final leaf midpoint from both local Z sides. The exported-house real-controller entry and room traversal now pass. The collector/AI/map/raid suites were run; unrelated current-workspace map assertions are recorded in IMPLEMENTATION_PROGRESS.md. No production map scene was modified.

Master specification section 19 requires guidance after three unsuccessful attempts at the same blocker. The current report records the failure honestly; later architecture and production approval must not be inferred from a successful scene load.
