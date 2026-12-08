# Project: "Himatsubushi" – a cursor-survival game in Godot 4

## The game (read this first)
A tiny browser-style game. The player's MOUSE is the player. A pink creature
lives in a small square window and tries to hit the mouse cursor. It chases,
hops/pounces onto the cursor, and throws things (rockets, air bursts, long
pipes). Goal: survive as long as possible. One hit = game over. A timer counts
up, and that is the score. Attacks get faster and more varied the longer you
survive. Moving the mouse OUTSIDE the game window resets the score to 0.
It is inspired by an old Japanese Flash game called "ひまつぶし" (Avoider).
Do not copy any original assets; use simple placeholder shapes.

## Tech
- Godot 4.x, GDScript, Compatibility renderer.
- Small window, about 480x480.
- Hide the OS cursor and draw my own cursor sprite at the mouse position.
  The hitbox is a small circle.
- Keep it exportable to HTML5. Don't use anything that breaks web export.

## Hard rules to keep this SIMPLE (most important section)
1. Build ONE milestone at a time. After each, stop and tell me how to run
   and test it. Do not start the next until I say so.
2. No plugins, addons, autoloads, or external dependencies unless I ask.
3. No abstractions: no base classes, no custom resources, no event buses,
   no generic "systems". Plain scenes with one script each.
4. Placeholder art only: ColorRect, Polygon2D, or _draw(). No asset
   generation, no shaders, no particles until the game is fun.
5. Keep the whole project under ~10 files. Prefer a few small scripts over
   a clever architecture.
6. If a task seems like it needs more than ~50 lines in one go, split it.
7. When unsure, pick the simplest option and tell me in one sentence.
   Don't ask me questions you can answer yourself.
8. Don't refactor or "improve" working code unless I ask.

## Milestones
1. Window + hidden OS cursor + my cursor sprite following the mouse.
2. Pink creature (a plain pink shape) that chases the cursor.
3. Hit detection, game over, restart, and a count-up timer.
4. Pounce attack with a short warning before it lands, so it's dodgeable.
5. One projectile attack (a scene with Area2D, moves, frees itself offscreen).
6. Two more projectile types, copying the pattern from milestone 5.
7. Difficulty ramp: faster attacks and new attack types as time passes.
8. Reset the score when the mouse leaves the window.
9. Basic sound and screen shake (only if I ask).

## Reference (read, don't install)
- Godot's official "Dodge the Creeps" demo is the closest structure to copy:
  github.com/godotengine/godot-demo-projects, folder 2d/dodge_the_creeps.
  Follow its style: small scenes, one script each, signals for game over.
- Only if I later ask for complex bullet patterns, these exist:
  BulletUpHell (github.com/Dark-Peace/BulletUpHell) and Godot Projectile
  Engine (github.com/AzyrGames/GodotProjectileEngine). Do NOT use them now.

Start with milestone 1 only.