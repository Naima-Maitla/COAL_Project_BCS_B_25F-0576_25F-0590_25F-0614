# Super Mario Engine - COAL Semester Project (Fall 2026)

A 16-bit side-scrolling platform game written in x86 Assembly (NASM),
running in DOSBox. VGA Mode 13h (320x200, 256 colours).

Group #07 | Section BCS-3B | EL2003 Computer Organization and Assembly Language

## Team Members and Modules
| Name | Roll No | Modules |
|------|---------|---------|
| Maryam Arif  | 25F-0614 | 1-5: Program skeleton, video mode, level map and tiles, sprites, frame buffer |
| Naima Maitla | 25F-0590 | 6-10: Camera, keyboard ISR, timer, player physics, collision |
| Zainab Abid  | 25F-0576 | 11-15: Enemies and shells, blocks/coins/power-ups, score/HUD, game states, win/lose/restart/exit |

Bonus features were built together by all three members.

## Build
Requires NASM.

    nasm -f bin src/mario.asm -o build/MARIO.COM

or run build.bat on Windows.

## Run (DOSBox v0.74-3 or later)

    mount c C:\path\to\COAL_Project\build
    c:
    MARIO.COM

## Controls
| Key | Action |
|-----|--------|
| Left / Right arrow | Move |
| Left Shift | Run |
| Space | Jump (hold = higher jump) |
| Up / Down | Move menu highlight |
| Enter | Select / continue |
| P | Pause / resume |
| Esc | Back to title (exit from title) |
| R | Play again (Game Over / Course Clear screen) |

## Memory Choices
The program is a single-segment .COM file. At start it shrinks its own
memory block (INT 21h, AH=4Ah) and then allocates 4000 paragraphs
(64,000 bytes) with INT 21h, AH=48h. This second segment is the
off-screen frame buffer. Each frame is cleared with REP STOSW, drawn
into the buffer, then copied to video memory (A000h) with REP MOVSW.
The segment is freed on exit.

## Game States
Handled by a state variable and a jump table (state_table).
- TITLE: menu with START GAME / EXIT. Up/Down moves highlight, Enter selects, Esc exits.
- PLAYING: normal gameplay. P pauses, Esc returns to title, death or flag changes state.
- PAUSED: updates and clock are frozen, "PAUSED" box shown. P resumes.
- DYING: death animation (hop and fall), then LIFE LOST or GAME OVER.
- LIFE LOST: shows world name and lives left, then restarts the level.
- WIN SEQUENCE: Mario slides down the pole while the flag lowers.
- LEVEL COMPLETE: time left is converted to points (x50). After World 1-1 the
  game continues to World 1-2; after World 1-2, Enter returns to the title.
- GAME OVER: final score shown. Enter returns to title, R starts a new game.

## Bonus Features
1. Sound effects (PC speaker: jump, coin, stomp, game over tune)
2. Walking animation (4-step walk cycle, jump frames, small and super forms)
3. Second level (World 1-2) with automatic progression after Level 1

## Deviations from the Manual
1. Parameter passing: TileAt, IsSolid, CheckBody, Overlap and StompOrHurt
   take inputs on the stack. Most other procedures (PutPixel, FillRect,
   DrawSprite, DrawTile, AddScore) use registers or named global variables.
2. Speeds: Goomba and Koopa walk at 1 px/frame (manual: 0.5 and 0.75).
   The mushroom moves at 2 px/frame (manual: 1).
3. Enemy movement: enemies have no gravity and walk at ground level.
   Goombas and Koopas both turn around at ledges (manual: Goombas fall).
4. Stomp test: compares Mario's feet in the current frame with the upper
   half of the enemy (manual: previous frame).
5. Coins and tile codes: free coins are stored in a separate table
   (coin_x, coin_y). Stair blocks reuse the ground tile, and "?" block
   contents are stored in qb_table.
6. Win sequence: Mario slides down the pole and the level ends; he does not
   walk to the castle. The flag pole is 9 tiles high (manual: 7).
7. Timings: death animation about 2.3 s, Life-lost screen about 2.5 s,
   flat Goomba about 0.7 s.
8. Pause: Esc does not work while paused. Press P first, then Esc.
9. Extra key: R restarts from the Game Over and Course Clear screens.
10. The game has two levels (bonus); the manual describes one.
11. No debug keys are included.

## Known Limitations
1. No saved high score. It could be added using DOS INT 21h file services.
2. Fire flower, fireballs, score pop-ups and the "hurry" blink are not implemented.
3. Enemies do not collide with each other (only sliding shells kill them),
   and enemies far behind the camera are not removed.
4. Some drawing procedures (DrawEnemies, DrawCoins) do not preserve every
   register they change. PUSH/POP pairs would fix this.
5. Bricks disappear without a debris animation and clouds do not scroll
   in parallax.

## Repository Layout
    src/    assembly source (mario.asm)
    build/  MARIO.COM
    docs/   report and screenshots
