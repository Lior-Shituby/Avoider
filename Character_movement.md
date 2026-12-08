# Enemy movement: "it has weight"

**In one sentence:** the creature is a heavy, springy blob living in a side-view
box. Gravity always pulls it down, it can only push off the floor, and once it
leaves the floor it is committed to its arc. That is what makes it feel real,
and it is also what makes it dodgeable.

- **Replaces:** milestone 2's straight-line float-chase.
- **Defines:** milestone 4 (pounce with a warning).
- **Lives in:** `creature.gd` only, plus 1 line in `main.gd`. No new files.
  Follows the rules in `Projectidea.md`: one script, no abstractions,
  placeholder art drawn with `_draw()`.

---

## 1. The world

- Side view. The 480×480 window is a closed box: floor, ceiling, two walls.
- Gravity points down. In Godot, down is **+y**, so "up" means negative `velocity.y`.
- The cursor ignores the world (it's your mouse). Only the creature obeys the rules.
- The floor is the bottom edge of the window. The creature's center rests at
  `floor_y = 480 - radius` (458 with the current radius of 22).

---

## 2. The rules

### Physics: never broken
1. **Gravity always applies in the air.** Nothing hovers, not even for one frame.
2. **It can only push off the floor.** In the air it follows its arc. No steering.
3. **It has limits.** It can't jump higher than `max_jump_height`, and it can't
   move sideways faster than `max_air_speed`. Some spots are out of reach.
4. **The box is solid.** Walls bounce it back softly and it loses speed. The
   ceiling stops its rise. A fast landing slides a little before stopping.
5. **The world never pauses.** At game over the brain switches off, but physics
   keeps running: it finishes its jump and lands instead of freezing mid-air.

### Behavior: how it acts like an animal
1. **Every jump costs time:** a crouch before it, a recovery after it. A bigger
   jump means a deeper crouch and a longer recovery.
2. **It moves by hopping**, never by sliding or floating.
3. **Hop, hop, pounce.** It hops toward you a few times, then pounces when
   you're in range.
4. **It always watches you.** Eyes track the cursor in every state, even mid-air.
5. **A little randomness.** Timings and hop heights vary by ±20%, so it never
   feels like a metronome.

---

## 3. Why this is fair (the core loop)

The pounce aims at where the cursor is **at the moment of takeoff**. After that
the arc is fixed.

- Stand still: you get hit.
- Watch the crouch, then move the moment it leaves the ground: you dodge.

**The crouch is the warning. The airtime is your dodge window.**
With default numbers, a pounce at a cursor 200 px away and 150 px up takes
**0.71 s** to arrive (checked with a 60 Hz simulation).

> Keep `crouch_time` at **0.2 s or more**, roughly human reaction time.
> Any lower and the pounce stops being dodgeable.

---

## 4. States

```
GROUND ──hop────────────────────────▶ AIR ──touches floor──▶ LAND ──recovered──▶ GROUND
   └────pounce──▶ CROUCH ──crouch over──▶ AIR
```

| State  | What physics does              | Ends when                    | Goes to                         |
|--------|--------------------------------|------------------------------|---------------------------------|
| GROUND | slides to a stop               | wait is over (brain on only) | AIR (hop) or CROUCH             |
| CROUCH | stands still, sinks, trembles  | `crouch_time` is over        | AIR (pounce, aimed **now**)     |
| AIR    | gravity, walls, ceiling        | touches the floor            | LAND                            |
| LAND   | slides to a stop, squashed     | recovery time is over        | GROUND                          |

There are 4 states, held in an `enum` and a `match` in `_physics_process`.
Nothing more.

---

## 5. The jump math (one function for hops and pounces)

It picks the peak of the jump first, then works out the launch speed that hits
that peak and passes through the target.

```gdscript
## Jump so the arc passes through `target`, peaking `arc` px above
## the higher of (start, target). Limited by max_jump_height and max_air_speed.
func launch_toward(target: Vector2, arc: float) -> void:
	target.y = minf(target.y, floor_y())
	var top := minf(position.y, target.y) - arc
	top = maxf(top, floor_y() - max_jump_height)   # can't jump higher than this
	var rise := position.y - top
	var fall := maxf(target.y - top, 0.0)
	var flight_time := sqrt(2.0 * rise / world_gravity) + sqrt(2.0 * fall / world_gravity)
	velocity.y = -sqrt(2.0 * world_gravity * rise)
	velocity.x = clampf((target.x - position.x) / flight_time, -max_air_speed, max_air_speed)
```

- **Why this way:** it always has an answer (no impossible jumps, no NaN). The
  same function does both moves:
  - hop: the target is a spot on the floor ahead
  - pounce: the target is the cursor
- **Out of reach:** if the cursor is higher than the creature can jump, the
  peak is capped. It jumps as high as it can and falls short, like a cat
  missing a shelf. This is on purpose: the top ~75 px of the box is the
  "safe-ish" zone that projectiles (milestones 5–6) will cover later.
- **Gravity sets the speed:** raise `world_gravity` and every jump keeps its shape
  but happens faster, because the math reads `world_gravity`. That's the main
  difficulty knob.

### Verified numbers (60 Hz sim, defaults)

| Jump                                     | Time to target | Misses target by       |
|------------------------------------------|----------------|------------------------|
| Pounce, 200 px right / 150 px up, g=1800 | 0.71 s         | 3.6 px                 |
| Same pounce, g=3000                      | 0.55 s         | 1.5 px                 |
| Hop, 70 px                               | 0.37 s airtime | 5.6 px                 |
| Cursor at y=40 (out of reach)            | peaks at y=98  | falls short, as intended |

---

## 6. Moving in the air: exact, not approximate

```gdscript
position += velocity * delta + Vector2(0.0, 0.5 * world_gravity * delta * delta)
velocity.y += world_gravity * delta
```

This is exact for constant gravity, so the real arc matches the math in §5.
The usual `velocity += g*dt; position += v*dt` drifts about 10 px off target.
Use `_physics_process` (fixed 60 Hz) so every jump is identical.

---

## 7. Bumping into the box

```gdscript
func bump_walls_and_ceiling() -> void:
	var w := get_viewport_rect().size.x
	if position.x < radius or position.x > w - radius:
		position.x = clampf(position.x, radius, w - radius)
		velocity.x *= -wall_bounce          # soft rebound, loses energy
	if position.y < radius:
		position.y = radius
		velocity.y = 0.0                     # bonk: upward speed gone, starts falling

func land() -> void:
	squash = clampf(velocity.y / 1500.0, 0.0, 1.0) * max_squash   # harder hit = flatter
	position.y = floor_y()
	velocity.y = 0.0
	set_state(State.LAND)                    # keeps velocity.x, so it slides

func slide_to_stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	position.x += velocity.x * delta
	bump_walls_and_ceiling()
```

---

## 8. The brain (runs only in GROUND, only while the game is on)

```gdscript
func decide() -> void:
	var cursor := get_global_mouse_position()
	if hops_left <= 0 and position.distance_to(cursor) < pounce_range:
		hops_left = randi_range(min_hops, max_hops)
		set_state(State.CROUCH)
		return
	hops_left -= 1
	pouncing = false
	var step := clampf(cursor.x - position.x, -hop_reach, hop_reach)
	launch_toward(Vector2(position.x + step, floor_y()), hop_height * randf_range(0.8, 1.2))
	set_state(State.AIR)
```

If the cursor is straight above, `step` is about 0, so it hops in place.
That reads as "excited, waiting for you", which is fine.

---

## 9. The whole loop (skeleton)

```gdscript
enum State { GROUND, CROUCH, AIR, LAND }

var state := State.AIR
var state_time := 0.0        # seconds in the current state
var wait := 0.0              # randomized idle time for this GROUND visit
var velocity := Vector2.ZERO
var pouncing := false        # current jump is a pounce (not a hop)
var hops_left := 2
var squash := 0.0            # 0 = round, max_squash = flattest (visual only)
var active := false          # brain on/off; physics ignores this

@onready var radius: float = $CollisionShape2D.shape.radius

func floor_y() -> float:
	return get_viewport_rect().size.y - radius

func _physics_process(delta: float) -> void:
	state_time += delta
	match state:
		State.GROUND:
			slide_to_stop(delta)
			if active and state_time > wait:
				decide()
		State.CROUCH:
			if state_time > crouch_time:
				pouncing = true
				launch_toward(get_global_mouse_position(), pounce_arc)
				set_state(State.AIR)
		State.AIR:
			position += velocity * delta + Vector2(0.0, 0.5 * world_gravity * delta * delta)
			velocity.y += world_gravity * delta
			bump_walls_and_ceiling()
			if position.y >= floor_y():
				land()
		State.LAND:
			slide_to_stop(delta)
			if state_time > (pounce_recover if pouncing else hop_recover):
				set_state(State.GROUND)

func set_state(new_state: State) -> void:
	state = new_state
	state_time = 0.0
	wait = idle_time * randf_range(0.5, 1.5)

func start(at: Vector2) -> void:     # called by main.gd
	position = at
	velocity = Vector2.ZERO
	hops_left = randi_range(min_hops, max_hops)
	active = true
	set_state(State.AIR)              # drops in from wherever it was placed
```

`stop()` only sets `active = false`. Physics keeps going (rule 5).

**`main.gd` change (1 line):** spawn at the top of the far side so it falls in:
`creature.start(Vector2(farthest_corner(get_global_mouse_position()).x, 30))`

---

## 10. Selling the weight (visuals only, hitbox never changes)

The collision circle stays the same size all the time, so hits stay
predictable. Only the drawing squashes and stretches.

| Moment       | What you see                                          | Why it matters                  |
|--------------|-------------------------------------------------------|---------------------------------|
| Rising / falling | stretched tall: `s = clamp(abs(vy) / 2500, 0, 0.25)`, scale `(1/(1+s), 1+s)` | shows speed |
| Landing      | flattened, wider than tall, more after a bigger fall  | shows weight and impact         |
| Crouch       | sinks lower as the crouch goes on + tiny side tremble | **the warning**                 |
| Always       | soft shadow on the floor, smaller the higher it is    | shows height and where "down" is |
| Always       | eyes track the cursor                                 | shows intent: it's hunting you  |

Rules for drawing:
- **Keep volume:** when it gets taller it gets thinner (`sx ≈ 1 / sy`).
- **Ground squash is anchored at the feet** so it sinks into the floor instead
  of lifting off: `draw_set_transform(Vector2(0, r * (1 - sy)), 0, Vector2(sx, sy))`.
  Air stretch is centered on the body.
- **Squash recovers quickly:** `squash = move_toward(squash, 0.0, 3.0 * delta)` (about 0.15 s).
- **Shadow:** flat ellipse at the floor line, `r * clamp(1 - height / 400, 0.3, 1)`
  wide, black at 15% alpha. Draw it first, under the body.
- Call `draw_set_transform(Vector2.ZERO)` before drawing the shadow and eyes
  so they aren't squashed by mistake.

---

## 11. Tuning knobs (`@export` vars on Creature)

| Knob              | Default      | What it changes                                          |
|-------------------|--------------|----------------------------------------------------------|
| `world_gravity`         | 1800 px/s²   | higher = snappier, heavier. lower = floaty, moon-like     |
| `max_jump_height` | 360 px       | how much of the box it can reach (top ~75 px stays safe) |
| `max_air_speed`   | 700 px/s     | caps very long, flat pounces                             |
| `hop_height`      | 30 px        | bouncy vs. scooting                                      |
| `hop_reach`       | 70 px        | ground speed (about 120 px/s with defaults)              |
| `idle_time`       | 0.15 s       | pause between hops (×0.5–1.5 random)                     |
| `hop_recover`     | 0.06 s       | landing pause after a hop                                |
| `min_hops` / `max_hops` | 1 / 3  | hops between pounces                                     |
| `pounce_range`    | 260 px       | how close you must be before it pounces                  |
| `crouch_time`     | 0.45 s       | **the warning.** Never below 0.2 s                       |
| `pounce_arc`      | 50 px        | how far it arcs over the target. lower = flatter, faster |
| `pounce_recover`  | 0.4 s        | your breathing room after a pounce                       |
| `wall_bounce`     | 0.35         | 0 = splats on the wall, 1 = rubber ball                  |
| `ground_friction` | 2400 px/s²   | how far it slides after landing                          |
| `max_squash`      | 0.45         | how jelly-like it looks                                  |
| `color`           | `#ff5fa2`    | (already exists)                                         |

The old `start_speed` and `speed_gain` from milestone 2 go away.

---

## 12. Difficulty hooks (for milestone 7, not now)

| Knob             | Start     | Late game | Effect                              |
|------------------|-----------|-----------|-------------------------------------|
| `crouch_time`    | 0.45 s    | 0.22 s    | shorter warning                     |
| `world_gravity`        | 1800      | 3000      | same arcs, ~25% faster              |
| `min/max_hops`   | 1–3       | 0–1       | pounces more often                  |
| `pounce_recover` | 0.4 s     | 0.15 s    | less breathing room                 |
| `aim_lead` (new) | 0         | 0.5       | aims ahead of a moving cursor       |

---

## 13. Build order (one step at a time, test each, then stop)

Each step is under ~50 lines and leaves the game playable.

1. **Gravity + the box.** State machine with GROUND / AIR / LAND, exact air
   motion, floor, walls, ceiling. Brain off. Swap the spawn line in `main.gd`.
   *Test:* it drops in from the top and settles on the floor. It never leaves the window.
2. **Hopping.** `launch_toward` + `decide()` with hops only.
   *Test:* it hops along the floor toward the cursor's x position and hops in place under it.
3. **Weight visuals.** Squash on landing, stretch in the air, floor shadow.
   *Test:* landings look heavy and the shadow shrinks when it's high.
4. **Crouch + pounce (= milestone 4).** CROUCH state, sink + tremble, pounce
   aimed at takeoff.
   *Test:* hold still and you get hit. Move when it takes off and you dodge it.
5. **Walls, ceiling, out of reach.** Wall rebound, ceiling bonk, capped jump
   height.
   *Test:* pounce it into a corner and it rebounds. Park the cursor at the very
   top and it jumps and falls short.

---

## 14. Not now (ideas for later, only if asked)

- Wall cling + wall jump, so it can reach high corners.
- Aim lead (`aim_lead`) to predict where a moving cursor will be.
- Landing marker on the floor during a pounce.
- Dust puffs on landing (particles are banned until the game is fun).
- Platforms. These would need `CharacterBody2D` + `StaticBody2D`.

---

## 15. Decisions (one line each)

- **Manual physics on the existing Area2D**, not CharacterBody2D/RigidBody2D:
  the world is an empty box, so a few lines of math are simpler and every arc
  is exact. Revisit only if platforms are added.
- **`_physics_process` at a fixed 60 Hz**, so every jump comes out the same.
- **Aim at takeoff, not at crouch start:** aiming at crouch start would make
  dodging trivial. Aiming at takeoff makes the player read the crouch.
- **Hitbox never squashes:** fairness beats visual accuracy.
- **Named `world_gravity`, not `gravity`:** `Area2D` already has a built-in
  `gravity` property, and the script fails to compile if you reuse that name.
