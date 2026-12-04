; ==========================================================
;  SUPER MARIO ENGINE - Group #07 - BCS 3B
;  Maryam Arif  (25F-0614) : Modules 1-5
;  Naima Maitla (25F-0590) : Modules 6-10
;  Zainab Abid  (25F-0576) : Modules 11-15
;  Bonus (all three)       : sound, walking animation, level 2
; ==========================================================

CPU 8086

ORG 100h

JMP start

; ==================================================
; 				MODULE 1: CONSTANTS
; ==================================================

SCREEN_WIDTH  EQU 320
SCREEN_HEIGHT EQU 200

MAP_WIDTH     EQU 60
MAP_HEIGHT    EQU 12

TILE_SIZE     EQU 16
SPRITE_SIZE   EQU 16

BUFFER_SIZE   EQU 64000
BUFFER_WORDS  EQU 32000

TILE_EMPTY    EQU 0
TILE_GROUND   EQU 1
TILE_BRICK    EQU 2
TILE_QUESTION EQU 3

; ==================================================
; MODULE 1: VARIABLES
; ==================================================

game_state DB 0

mario_x DW 48
mario_y DW 160

pixel_x DW 0
pixel_y DW 0
pixel_color DB 15

rect_x DW 0
rect_y DW 0
rect_w DW 0
rect_h DW 0
rect_color DB 0

tile_row DW 0
tile_col DW 0
tile_id DB 0

sprite_x DW 48
sprite_y DW 160
sprite_row DW 0
sprite_col DW 0

buffer_seg DW 0

; ==================================================
; ORIGINAL AND WORKING MAP ARRAYS
; ==================================================

original_map:
    times 720 db 0

working_map:
    times 720 db 0

; ==================================================
;                 MARIO SPRITE
; ==================================================

mario_sprite:

    db 0,0,0,4,4,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,0,0,0
    db 0,0,6,6,6,14,14,14,14,6,14,0,0,0,0,0
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,0,0,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,14,0,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,6,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 0,4,4,4,1,4,4,4,4,1,4,4,4,0,0,0
    db 0,4,4,4,1,1,1,1,1,1,4,4,4,0,0,0
    db 0,0,1,1,14,1,1,1,1,14,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,6,6,1,1,1,1,1,1,6,6,0,0,0,0
    db 0,6,6,6,6,1,1,1,1,6,6,6,6,0,0,0
    db 6,6,6,6,6,0,0,0,0,6,6,6,6,6,0,0
    db 6,6,6,6,6,0,0,0,0,6,6,6,6,6,0,0

; ==================================================
; MEMBER 2 CONSTANTS
; ==================================================

SC_ESC          equ 01h
SC_P            equ 19h
SC_ENTER        equ 1Ch
SC_LSHIFT       equ 2Ah
SC_SPACE        equ 39h
SC_UP           equ 48h
SC_LEFT         equ 4Bh
SC_RIGHT        equ 4Dh
SC_DOWN         equ 50h

LEVEL_W_PIX     equ 960
MAX_CAMERA      equ 640
CAMERA_FOLLOW   equ 160
MAX_HERO_X      equ 944
PIT_Y           equ 192
HITBOX_LEFT     equ 2
HITBOX_RIGHT    equ 13
TILE_FLAG_POLE  equ 12
START_FEET_Y    equ 176

WALK_ACCEL      equ 0020h
FRICTION        equ 0010h
BRAKE_FORCE     equ 0040h
MAX_WALK        equ 0180h
MAX_RUN         equ 0280h
GRAVITY         equ 0040h
JUMP_START      equ 0FA80h
JUMP_CUTOFF     equ 0FE00h
MAX_FALL        equ 0400h
STOMP_BOUNCE    equ 0FD00h
STOMP_LOW       equ 0FE80h
INVULN_FRAMES   equ 60

PIT_DIVISOR     equ 39773
TICKS_PER_SEC   equ 30

; ==================================================
; MEMBER 2 DATA
; ==================================================

key_table       times 128 db 0

old_kb_off      dw 0
old_kb_seg      dw 0
old_timer_off   dw 0
old_timer_seg   dw 0

tick_count      dw 0
last_tick       dw 0
second_base     dw 0
time_left       dw 300

hero_x          dw 32
hero_x_frac     db 0
hero_y          dw START_FEET_Y*256
hero_vx         dw 0
hero_vy         dw 0

on_ground       db 1
facing          db 1
form            db 0
hp              db 1
invuln_timer    dw 0
stomp_chain     db 0
jump_locked     db 0
pose            db 0
prev_feet_px    dw 0

pit_dead        db 0
flag_touched    db 0
flag_row        dw 0
head_hit        db 0
head_hit_x      dw 0
head_hit_y      dw 0

camera_x        dw 0
new_x           dw 0
new_frac        db 0
new_feet        dw 0

; ==================================================
; MEMBER 3 : MACROS (long conditional jumps + helpers)
; ==================================================


; ==================================================
; MEMBER 3 : CONSTANTS
; ==================================================

ST_TITLE        EQU 0
ST_PLAY         EQU 1
ST_PAUSE        EQU 2
ST_DYING        EQU 3
ST_LIFELOST     EQU 4
ST_FLAG         EQU 5
ST_CLEAR        EQU 6
ST_GAMEOVER     EQU 7

SC_R            EQU 13h

TILE_USED       EQU 4

TILE_PIPE_TL    EQU 6               ; pipe top-left
TILE_PIPE_TR    EQU 7               ; pipe top-right
TILE_PIPE_BL    EQU 8               ; pipe body-left
TILE_PIPE_BR    EQU 9               ; pipe body-right

EN_MAX          EQU 6
EN_NONE         EQU 0
EN_WAIT         EQU 1
EN_WALK         EQU 2
EN_SQUISH       EQU 3
EN_SHELL        EQU 4
EN_SLIDE        EQU 5
EN_FEET         EQU 176

COIN_MAX        EQU 12
START_LIVES     EQU 3

POLE_X          EQU 903
POLE_TOP        EQU 32
FLAG_START_Y    EQU 36
FLAG_END_Y      EQU 164

; ==================================================
; MEMBER 3 : DATA
; ==================================================

quit_flag       db 0
menu_sel        db 0
lives           db START_LIVES
coins           db 0
score_lo        dw 0
score_hi        dw 0

key_prev        times 128 db 0

font_off        dw 0
font_seg        dw 0
glyph_buf       times 8 db 0
text_x          dw 0
text_y          dw 0
text_color      db 15
text_scale      dw 1
num_buf         times 8 db 0
t_x             dw 0
t_col           db 0

spr_flip        db 0

state_timer     dw 0
death_y         dw 0
death_vy        dw 0
flag_y          dw FLAG_START_Y

; Mario box (set by CalcMarioBox) and generic object box (set by caller)
m_l             dw 0
m_r             dw 0
m_t             dw 0
m_b             dw 0
o_l             dw 0
o_r             dw 0
o_t             dw 0
o_b             dw 0

; enemies (arrays) -------------------------------------------------
cur_en          dw 0
en_type         times EN_MAX db 0
en_state        times EN_MAX db 0
en_timer        times EN_MAX db 0
en_dir          times EN_MAX db 0
en_x            times EN_MAX dw 0

init_en_type    db 0,0,1,0,0,1
init_en_x       dw 240,420,520,580,660,750

; working copy of the enemy being processed
e_type          db 0
e_state         db 0
e_timer         db 0
e_dir           dw 0
e_x             dw 0
t_speed         dw 1
t_mode          db 0
t_nx            dw 0

; blocks / mushroom / coin pop -------------------------------------
hh_row          dw 0
hh_col          dw 0
hh_idx          dw 0
hh_offsets      dw 0, -6, 5

used_count      dw 0
used_list       times 16 dw 0

mush_on         db 0
mush_rise       db 0
mush_x          dw 0
mush_y          dw 0
mush_top        dw 0
mush_dir        dw 1

pop_on          db 0
pop_t           db 0
pop_x           dw 0
pop_y           dw 0

coin_x          dw 88,104,120,352,368,384,448,480,608,624,640,672
coin_y          dw 108,108,108,118,110,118,150,150,118,110,118,100
coin_got        times COIN_MAX db 0

; stomp chain points (stomp no. 1..10); stomp no. 11+ gives a 1-UP
stomp_table     dw 100,200,400,500,800,1000,2000,4000,5000,8000

; level edit table: row, col, tile ------------------------------------
level_extras:
dw (11)*MAP_WIDTH+(22)
db TILE_EMPTY
dw (11)*MAP_WIDTH+(23)
db TILE_EMPTY
dw (11)*MAP_WIDTH+(38)
db TILE_EMPTY
dw (11)*MAP_WIDTH+(39)
db TILE_EMPTY
dw (11)*MAP_WIDTH+(40)
db TILE_EMPTY
dw (10)*MAP_WIDTH+(18)
db TILE_GROUND
dw (9)*MAP_WIDTH+(44)
db TILE_GROUND
dw (10)*MAP_WIDTH+(44)
db TILE_GROUND
dw (9)*MAP_WIDTH+(45)
db TILE_GROUND
dw (10)*MAP_WIDTH+(45)
db TILE_GROUND
dw (10)*MAP_WIDTH+(49)
db TILE_GROUND
dw (9)*MAP_WIDTH+(50)
db TILE_GROUND
dw (10)*MAP_WIDTH+(50)
db TILE_GROUND
dw (8)*MAP_WIDTH+(51)
db TILE_GROUND
dw (9)*MAP_WIDTH+(51)
db TILE_GROUND
dw (10)*MAP_WIDTH+(51)
db TILE_GROUND
dw (7)*MAP_WIDTH+(52)
db TILE_GROUND
dw (8)*MAP_WIDTH+(52)
db TILE_GROUND
dw (9)*MAP_WIDTH+(52)
db TILE_GROUND
dw (10)*MAP_WIDTH+(52)
db TILE_GROUND
dw (8)*MAP_WIDTH+(6)
db TILE_QUESTION
dw (8)*MAP_WIDTH+(28)
db TILE_BRICK
dw (8)*MAP_WIDTH+(29)
db TILE_QUESTION
dw (8)*MAP_WIDTH+(30)
db TILE_BRICK
dw (8)*MAP_WIDTH+(31)
db TILE_QUESTION
dw (8)*MAP_WIDTH+(32)
db TILE_BRICK
dw (2)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (3)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (4)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (5)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (6)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (7)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (8)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (9)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
dw (10)*MAP_WIDTH+(56)
db TILE_FLAG_POLE
; ---- pipe 1: 2 tiles high at columns 12-13 (rows 9-10) ----
dw (9)*MAP_WIDTH+(12)
db TILE_PIPE_TL
dw (9)*MAP_WIDTH+(13)
db TILE_PIPE_TR
dw (10)*MAP_WIDTH+(12)
db TILE_PIPE_BL
dw (10)*MAP_WIDTH+(13)
db TILE_PIPE_BR
; ---- pipe 2: 3 tiles high at columns 34-35 (rows 8-10) ----
dw (8)*MAP_WIDTH+(34)
db TILE_PIPE_TL
dw (8)*MAP_WIDTH+(35)
db TILE_PIPE_TR
dw (9)*MAP_WIDTH+(34)
db TILE_PIPE_BL
dw (9)*MAP_WIDTH+(35)
db TILE_PIPE_BR
dw (10)*MAP_WIDTH+(34)
db TILE_PIPE_BL
dw (10)*MAP_WIDTH+(35)
db TILE_PIPE_BR
; ---- 5th "?" block (coin) at row 8, column 20 ----
dw (8)*MAP_WIDTH+(20)
db TILE_QUESTION
    dw 0FFFFh

qb_table:
dw (8)*MAP_WIDTH+(6)
db 1
dw (8)*MAP_WIDTH+(10)
db 0
dw (8)*MAP_WIDTH+(29)
db 0
dw (8)*MAP_WIDTH+(31)
db 1
dw (8)*MAP_WIDTH+(20)
db 0
    dw 0FFFFh

; strings ----------------------------------------------------------
str_title       db 'SUPER MARIO',0
str_engine      db 'E N G I N E',0
str_item0       db 'START GAME',0
str_item1       db 'EXIT',0
str_group       db 'Group #07 | Zainab, Naima, Maryam',0
str_help1       db 'ARROWS=MOVE  SPACE=JUMP  SHIFT=RUN',0
str_help2       db 'P=PAUSE  ESC=MENU  ENTER=SELECT',0
str_score       db 'SCORE',0
str_coins       db 'COINS',0
str_lives       db 'LIVES',0
str_time        db 'TIME',0
str_health      db 'HEALTH',0
str_world       db 'WORLD 1-1',0
str_small       db 'SMALL',0
str_super       db 'SUPER',0
str_paused      db 'PAUSED',0
str_paused2     db 'PRESS P TO RESUME',0
str_gameover    db 'GAME OVER',0
str_final       db 'SCORE: ',0
str_coins_c     db 'COINS:',0
str_time_c      db 'TIME:',0
str_press_enter db 'Press ENTER for the title',0
str_press_r     db 'Press R to play again',0
str_clear       db 'COURSE CLEAR!',0
str_getready    db 'GET READY!',0
exit_message    db 13,10,'Thanks for playing SUPER MARIO ENGINE - Group #07',13,10,'$'

; ==================================================
; MEMBER 3 : SPRITES (original artwork, 16 x 16)
; ==================================================

spr_goomba:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,6,6,6,6,6,6,0,0,0,0,0
    db 0,0,0,6,6,6,6,6,6,6,6,6,6,0,0,0
    db 0,0,6,6,6,6,6,6,6,6,6,6,6,6,0,0
    db 0,6,6,6,6,6,6,6,6,6,6,6,6,6,6,0
    db 0,6,6,16,16,6,6,6,6,6,6,16,16,6,6,0
    db 6,6,6,15,15,16,16,6,6,16,16,15,15,6,6,6
    db 6,6,6,15,15,15,16,6,6,16,15,15,15,6,6,6
    db 6,6,6,15,15,15,6,6,6,6,15,15,15,6,6,6
    db 6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
    db 0,6,6,6,6,6,14,14,14,14,6,6,6,6,6,0
    db 0,0,0,6,6,14,14,14,14,14,14,6,6,0,0,0
    db 0,0,0,0,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,16,16,16,16,14,14,14,14,16,16,16,16,0,0
    db 0,16,16,16,16,16,16,0,0,16,16,16,16,16,16,0
    db 0,16,16,16,16,16,0,0,0,0,16,16,16,16,16,0

spr_goomba_flat:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,6,6,6,6,6,6,6,6,6,6,0,0,0
    db 0,6,6,6,15,15,6,6,6,6,15,15,6,6,6,0
    db 6,6,6,6,16,16,6,6,6,6,16,16,6,6,6,6
    db 6,6,6,6,6,14,14,14,14,14,14,6,6,6,6,6
    db 0,16,16,16,16,16,14,14,14,14,16,16,16,16,16,0
    db 16,16,16,16,16,16,0,0,0,0,16,16,16,16,16,16

spr_koopa:
    db 0,0,0,0,14,14,14,14,0,0,0,0,0,0,0,0
    db 0,0,0,14,14,14,14,14,14,0,0,0,0,0,0,0
    db 0,0,0,14,15,16,14,14,14,0,0,0,0,0,0,0
    db 0,0,0,14,14,14,14,14,14,0,0,0,0,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,0,0,0,0,0,0
    db 0,0,0,0,14,14,14,14,14,14,10,10,10,0,0,0
    db 0,0,0,10,10,10,10,10,10,10,10,10,10,10,0,0
    db 0,0,10,10,2,10,10,10,10,10,2,10,10,10,0,0
    db 0,10,10,2,2,2,10,10,10,2,2,2,10,10,10,0
    db 0,10,10,10,2,10,10,10,10,10,2,10,10,10,10,0
    db 0,10,10,10,10,10,10,10,10,10,10,10,10,10,10,0
    db 0,0,14,14,14,14,14,14,14,14,14,14,14,14,0,0
    db 0,0,14,14,14,14,14,14,14,14,14,14,14,14,0,0
    db 0,0,0,14,14,14,0,0,0,0,14,14,14,0,0,0
    db 0,0,16,16,16,16,16,0,0,16,16,16,16,16,0,0
    db 0,0,16,16,16,16,16,0,0,16,16,16,16,16,0,0

spr_shell:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,10,10,10,10,10,10,0,0,0,0,0
    db 0,0,0,10,10,10,10,10,10,10,10,10,10,0,0,0
    db 0,0,10,10,2,10,10,10,10,10,10,2,10,10,0,0
    db 0,10,10,2,2,2,10,10,10,10,2,2,2,10,10,0
    db 0,10,10,10,2,10,10,10,10,10,10,2,10,10,10,0
    db 0,10,10,10,10,10,10,10,10,10,10,10,10,10,10,0
    db 0,14,14,10,10,10,10,10,10,10,10,10,10,14,14,0
    db 0,14,14,14,14,14,14,14,14,14,14,14,14,14,14,0
    db 0,0,14,14,14,14,14,14,14,14,14,14,14,14,0,0
    db 0,0,0,16,16,16,16,16,16,16,16,16,16,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_mushroom:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,0,4,4,4,15,15,15,15,4,4,4,0,0,0
    db 0,0,4,4,15,15,15,15,15,15,15,15,4,4,0,0
    db 0,4,4,15,15,15,15,4,4,15,15,15,15,4,4,0
    db 0,4,4,15,15,15,15,4,4,15,15,15,15,4,4,0
    db 4,4,4,4,15,15,4,4,4,4,15,15,4,4,4,4
    db 4,4,4,4,4,4,4,4,4,4,4,4,4,4,4,4
    db 4,4,4,4,4,4,4,4,4,4,4,4,4,4,4,4
    db 0,16,16,16,16,16,16,16,16,16,16,16,16,16,16,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,14,0,0,0
    db 0,0,0,14,14,14,16,14,14,16,14,14,14,0,0,0
    db 0,0,0,14,14,14,16,14,14,16,14,14,14,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,14,0,0,0
    db 0,0,0,0,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_coin_a:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,14,14,14,14,14,14,0,0,0,0,0
    db 0,0,0,0,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,0,14,14,14,6,6,6,6,14,14,14,0,0,0
    db 0,0,0,14,14,6,14,14,14,14,6,14,14,0,0,0
    db 0,0,14,14,14,6,14,14,14,14,6,14,14,14,0,0
    db 0,0,14,14,14,6,14,14,14,14,6,14,14,14,0,0
    db 0,0,14,14,14,6,14,14,14,14,6,14,14,14,0,0
    db 0,0,14,14,14,6,14,14,14,14,6,14,14,14,0,0
    db 0,0,14,14,14,6,14,14,14,14,6,14,14,14,0,0
    db 0,0,14,14,14,6,14,14,14,14,6,14,14,14,0,0
    db 0,0,0,14,14,6,14,14,14,14,6,14,14,0,0,0
    db 0,0,0,14,14,14,6,6,6,6,14,14,14,0,0,0
    db 0,0,0,0,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,0,0,0,14,14,14,14,14,14,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_coin_b:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,14,14,14,14,0,0,0,0,0,0
    db 0,0,0,0,0,14,14,14,14,14,14,0,0,0,0,0
    db 0,0,0,0,0,14,14,6,6,14,14,0,0,0,0,0
    db 0,0,0,0,0,14,6,14,14,6,14,0,0,0,0,0
    db 0,0,0,0,14,14,6,14,14,6,14,14,0,0,0,0
    db 0,0,0,0,14,14,6,14,14,6,14,14,0,0,0,0
    db 0,0,0,0,14,14,6,14,14,6,14,14,0,0,0,0
    db 0,0,0,0,14,14,6,14,14,6,14,14,0,0,0,0
    db 0,0,0,0,14,14,6,14,14,6,14,14,0,0,0,0
    db 0,0,0,0,14,14,6,14,14,6,14,14,0,0,0,0
    db 0,0,0,0,0,14,6,14,14,6,14,0,0,0,0,0
    db 0,0,0,0,0,14,14,6,6,14,14,0,0,0,0,0
    db 0,0,0,0,0,14,14,14,14,14,14,0,0,0,0,0
    db 0,0,0,0,0,0,14,14,14,14,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

spr_big_top:
    db 0,0,0,4,4,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,0,0,0
    db 0,0,6,6,6,14,14,14,14,6,14,14,0,0,0,0
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,14,0,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,14,14,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,6,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 0,4,4,4,1,4,4,4,4,1,4,4,4,0,0,0
    db 0,4,4,4,1,1,1,1,1,1,4,4,4,0,0,0
    db 0,0,1,1,14,1,1,1,1,14,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,6,6,1,1,1,1,1,1,1,1,6,6,0,0,0
    db 6,6,6,1,1,1,1,1,1,1,1,6,6,6,0,0
    db 6,6,6,6,1,1,1,1,1,1,6,6,6,6,0,0

spr_big_bottom:
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0
    db 0,6,6,6,6,6,0,0,6,6,6,6,6,0,0,0
    db 6,6,6,6,6,6,0,0,6,6,6,6,6,6,0,0
    db 6,6,6,6,6,6,0,0,6,6,6,6,6,6,0,0

; ==================================================
; INTEGRATED MAIN PROGRAM (state machine - Member 3)
; ==================================================

start:
    push cs
    pop ds

    mov ax, cs
    mov ss, ax
    mov sp, stack_top

    mov ax, cs
    mov es, ax
    mov bx, program_end
    add bx, 15

    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1

    mov ah, 4Ah
    int 21h
    jnc memory_resize_ok
    jmp near memory_error

memory_resize_ok:

    mov bx, 4000
    mov ah, 48h
    int 21h
    jnc memory_alloc_ok
    jmp near memory_error

memory_alloc_ok:
    mov [buffer_seg], ax

    mov ax, 0013h
    int 10h

    call InitFont
    call ClearKeys
    call HookKeyboard
    call HookTimer

    mov byte [game_state], ST_TITLE
    mov byte [menu_sel], 0
    mov byte [quit_flag], 0

main_game_loop:
    call WaitTick
    call Sfx_Update             ; [BONUS] advance the current sound effect
    call UpdateState
    call SyncKeys

    cmp byte [quit_flag], 1
    jne main_game_loop

main_exit:
    call Sfx_Stop               ; [BONUS] silence the speaker before quitting
    call UnhookTimer
    call UnhookKeyboard

    mov ax, 0003h
    int 10h

    mov dx, exit_message
    mov ah, 09h
    int 21h

    mov ax, [buffer_seg]
    mov es, ax
    mov ah, 49h
    int 21h

    mov ax, 4C00h
    int 21h

; ==================================================
; RENDER FRAME
; ==================================================

RenderFrame:
    push ax
    push es

    mov ax, [buffer_seg]
    mov es, ax

    mov al, 9
    call ClearBuffer

    mov word [rect_x], 35
    mov word [rect_y], 25
    mov word [rect_w], 35
    mov word [rect_h], 8
    mov byte [rect_color], 15
    call FillRect

    mov word [rect_x], 220
    mov word [rect_y], 45
    mov word [rect_w], 45
    mov word [rect_h], 8
    mov byte [rect_color], 15
    call FillRect

    call DrawMap

    mov ax, [hero_x]
    sub ax, [camera_x]
    mov [sprite_x], ax

    mov ax, [hero_y]

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    sub ax, 16
    mov [sprite_y], ax

    call DrawSprite

    mov word [rect_x], 0
    mov word [rect_y], 192
    mov word [rect_w], 320
    mov word [rect_h], 8
    mov byte [rect_color], 6

    call FillRect
    call CopyBuffer

    pop es
    pop ax
    ret

; ==================================================
; CLEAR FRAME BUFFER
; ==================================================

ClearBuffer:
    push ax
    push cx
    push di

    xor di, di
    mov ah, al
    mov cx, BUFFER_WORDS

    cld
    rep stosw

    pop di
    pop cx
    pop ax
    ret

; ==================================================
; PUT PIXEL
; ==================================================

PutPixel:
    push ax
    push bx
    push dx
    push di

    mov ax, [pixel_x]
    cmp ax, SCREEN_WIDTH
    jae pixel_done

    mov ax, [pixel_y]
    cmp ax, SCREEN_HEIGHT
    jae pixel_done

    mov ax, [pixel_y]
    mov bx, SCREEN_WIDTH
    mul bx

    add ax, [pixel_x]
    mov di, ax

    mov al, [pixel_color]
    mov [es:di], al

pixel_done:
    pop di
    pop dx
    pop bx
    pop ax
    ret

; ==================================================
; FILL RECTANGLE
; ==================================================

FillRect:
    push ax
    push bx
    push cx
    push dx
    push di

    mov ax, [rect_y]
    mov bx, SCREEN_WIDTH
    mul bx

    add ax, [rect_x]
    mov di, ax

    mov bx, [rect_w]
    mov dx, [rect_h]

    cmp bx, 0
    je rect_done

    cmp dx, 0
    je rect_done

rect_row:
    mov cx, bx
    mov al, [rect_color]

    cld
    rep stosb

    add di, SCREEN_WIDTH
    sub di, bx

    dec dx
    jnz rect_row

rect_done:
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ==================================================
; RESET MAP
; ==================================================

ResetMap:
    push ax
    push cx
    push di
    push si
    push es

    mov ax, cs
    mov es, ax

    mov di, original_map
    xor al, al
    mov cx, 720

    cld
    rep stosb

    mov di, original_map + 660
    mov al, TILE_GROUND
    mov cx, 60

    rep stosb

    mov byte [original_map + 485], TILE_BRICK
    mov byte [original_map + 486], TILE_BRICK
    mov byte [original_map + 487], TILE_BRICK
    mov byte [original_map + 488], TILE_BRICK

    mov byte [original_map + 490], TILE_QUESTION

    mov si, original_map
    mov di, working_map
    mov cx, 720

    rep movsb

    pop es
    pop si
    pop di
    pop cx
    pop ax
    ret

; ==================================================
; GET TILE
; ==================================================

GetTile:
    push bx
    push si

    mov ax, [tile_row]
    mov bx, MAP_WIDTH
    mul bx

    add ax, [tile_col]

    mov si, working_map
    add si, ax

    mov al, [si]

    pop si
    pop bx
    ret

; ==================================================
; DRAW TILE
; ==================================================

DrawTile:
    push ax

    call GetTile
    mov [tile_id], al

    mov ax, [tile_col]

    shl ax, 1
    shl ax, 1
    shl ax, 1
    shl ax, 1

    sub ax, [camera_x]
    mov [rect_x], ax
    mov word [rect_w], TILE_SIZE

    cmp ax, 0
    jge dt_check_right

    neg ax
    cmp ax, TILE_SIZE
    jb dt_left_partial

    jmp near tile_done

dt_left_partial:
    sub word [rect_w], ax
    mov word [rect_x], 0
    jmp dt_x_ready

dt_check_right:
    cmp ax, SCREEN_WIDTH
    jl dt_right_visible

    jmp near tile_done

dt_right_visible:
    add ax, TILE_SIZE
    cmp ax, SCREEN_WIDTH
    jle dt_x_ready

    mov ax, SCREEN_WIDTH
    sub ax, [rect_x]
    mov [rect_w], ax

dt_x_ready:
    mov ax, [tile_row]

    shl ax, 1
    shl ax, 1
    shl ax, 1
    shl ax, 1

    mov [rect_y], ax
    mov word [rect_h], TILE_SIZE

    cmp byte [tile_id], TILE_EMPTY
    jne check_ground_tile

    jmp near tile_done

check_ground_tile:
    cmp byte [tile_id], TILE_GROUND
    je draw_ground

    cmp byte [tile_id], TILE_BRICK
    je draw_brick

    cmp byte [tile_id], TILE_QUESTION
    je draw_question

    ; ---- pipe tiles (codes 6..9) are drawn at draw_pipe ----
    cmp byte [tile_id], TILE_PIPE_TL
    jb dt_not_pipe
    cmp byte [tile_id], TILE_PIPE_BR
    ja dt_not_pipe
    jmp near draw_pipe

dt_not_pipe:
    jmp near tile_done

draw_ground:
    mov byte [rect_color], 6
    call FillRect

    mov ax, [tile_row]

    shl ax, 1
    shl ax, 1
    shl ax, 1
    shl ax, 1

    mov [rect_y], ax
    mov word [rect_h], 3
    mov byte [rect_color], 2

    call FillRect
    jmp tile_done

draw_brick:
    mov byte [rect_color], 6
    call FillRect

    mov word [rect_h], 2
    mov byte [rect_color], 14

    call FillRect
    jmp tile_done

draw_question:
    mov byte [rect_color], 14
    call FillRect

    mov ax, [rect_x]
    add ax, 5
    mov [rect_x], ax

    mov ax, [rect_y]
    add ax, 5
    mov [rect_y], ax

    mov word [rect_w], 6
    mov word [rect_h], 6
    mov byte [rect_color], 4

    call FillRect

tile_done:
    pop ax
    ret

; ---- pipe drawing (placed after the final RET to keep short jumps short) ----
draw_pipe:
    mov byte [rect_color], 2        ; green pipe body
    call FillRect

    cmp byte [tile_id], TILE_PIPE_TR
    ja dp_done                      ; body tiles have no rim
    mov word [rect_h], 4            ; light-green rim on the top tiles
    mov byte [rect_color], 10
    call FillRect

dp_done:
    jmp near tile_done

; ==================================================
; DRAW MAP
; ==================================================

DrawMap:
    push ax
    push bx
    push cx
    push dx

    mov ax, [camera_x]

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    mov bx, ax
    mov word [tile_row], 0

map_outer_loop:
    mov ax, bx
    mov [tile_col], ax

    mov cx, 20

    mov ax, [camera_x]
    and ax, 000Fh
    jz map_inner_loop_start

    inc cx

map_inner_loop_start:
map_inner_loop:
    call DrawTile
    inc word [tile_col]
    loop map_inner_loop

    inc word [tile_row]
    cmp word [tile_row], MAP_HEIGHT
    jl map_outer_loop

    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ==================================================
; DRAW SPRITE
; ==================================================

DrawSprite:
    push ax
    push bx
    push dx
    push si
    push di

    mov si, mario_sprite
    mov word [sprite_row], 0

sprite_outer_loop:
    mov word [sprite_col], 0

sprite_inner_loop:
    lodsb

    cmp al, 0
    je sprite_skip_pixel

    mov [pixel_color], al

    mov ax, [sprite_y]
    add ax, [sprite_row]

    cmp ax, 0
    jl sprite_skip_pixel

    cmp ax, SCREEN_HEIGHT
    jge sprite_skip_pixel

    mov bx, SCREEN_WIDTH
    mul bx
    mov dx, ax

    mov ax, [sprite_x]
    add ax, [sprite_col]

    cmp ax, 0
    jl sprite_skip_pixel

    cmp ax, SCREEN_WIDTH
    jge sprite_skip_pixel

    add dx, ax
    mov di, dx

    mov al, [pixel_color]
    mov [es:di], al

sprite_skip_pixel:
    inc word [sprite_col]
    cmp word [sprite_col], SPRITE_SIZE
    jl sprite_inner_loop

    inc word [sprite_row]
    cmp word [sprite_row], SPRITE_SIZE
    jl sprite_outer_loop

    pop di
    pop si
    pop dx
    pop bx
    pop ax
    ret

; ==================================================
; COPY BUFFER TO VGA
; ==================================================

CopyBuffer:
    push ax
    push cx
    push si
    push di
    push ds
    push es

    mov ax, [buffer_seg]
    mov ds, ax
    xor si, si

    mov ax, 0A000h
    mov es, ax
    xor di, di

    mov cx, BUFFER_WORDS

    cld
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret

; ==================================================
; ERROR MESSAGE
; ==================================================

memory_error:
    mov dx, memory_message
    mov ah, 09h
    int 21h

    mov ax, 4C01h
    int 21h

memory_message:
    db 'Not enough DOS memory for frame buffer.$'

; ==================================================
; TILE AT - BRIDGE BETWEEN MEMBER 1 AND MEMBER 2
; ==================================================

TileAt:
    push bp
    mov bp, sp

    push bx
    push dx
    push cx

    mov cx, [tile_row]
    push cx

    mov cx, [tile_col]
    push cx

    mov bx, [bp+6]
    mov ax, [bp+4]

    cmp bx, 0
    jl ta_edge

    cmp bx, LEVEL_W_PIX
    jge ta_edge

    cmp ax, 0
    jl ta_sky

    cmp ax, 192
    jge ta_sky

    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1

    mov [tile_col], bx

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    mov [tile_row], ax

    call GetTile
    xor ah, ah
    jmp ta_end

ta_edge:
    mov ax, 1
    jmp ta_end

ta_sky:
    xor ax, ax

ta_end:
    pop cx
    mov [tile_col], cx

    pop cx
    mov [tile_row], cx

    pop cx
    pop dx
    pop bx
    pop bp

    ret 4

; ==================================================
; KEYBOARD MODULE
; ==================================================

ClearKeys:
    push ax
    push cx
    push di
    push es

    push cs
    pop es

    mov di, key_table
    mov cx, 128
    xor al, al

    cld
    rep stosb

    pop es
    pop di
    pop cx
    pop ax
    ret

HookKeyboard:
    push ax
    push bx
    push dx
    push es

    mov ax, 3509h
    int 21h

    mov [old_kb_off], bx
    mov [old_kb_seg], es

    mov dx, KeyboardISR
    mov ax, 2509h
    int 21h

    pop es
    pop dx
    pop bx
    pop ax
    ret

UnhookKeyboard:
    push ax
    push dx
    push ds

    mov dx, [old_kb_off]
    mov ax, [old_kb_seg]
    mov ds, ax

    mov ax, 2509h
    int 21h

    pop ds
    pop dx
    pop ax
    ret

KeyboardISR:
    push ax
    push bx
    push ds

    push cs
    pop ds

    in al, 60h

    cmp al, 0E0h
    je ki_finish

    mov bl, al
    and bl, 7Fh
    xor bh, bh

    test al, 80h
    jnz ki_released

    mov byte [key_table + bx], 1
    jmp ki_finish

ki_released:
    mov byte [key_table + bx], 0

ki_finish:
    mov al, 20h
    out 20h, al

    pop ds
    pop bx
    pop ax
    iret

; ==================================================
; TIMER MODULE
; ==================================================

HookTimer:
    push ax
    push bx
    push dx
    push es

    mov ax, 351Ch
    int 21h

    mov [old_timer_off], bx
    mov [old_timer_seg], es

    mov dx, TimerISR
    mov ax, 251Ch
    int 21h

    mov al, 36h
    out 43h, al

    mov ax, PIT_DIVISOR
    out 40h, al

    mov al, ah
    out 40h, al

    pop es
    pop dx
    pop bx
    pop ax
    ret

UnhookTimer:
    push ax
    push dx
    push ds

    mov al, 36h
    out 43h, al

    xor al, al
    out 40h, al
    out 40h, al

    mov dx, [old_timer_off]
    mov ax, [old_timer_seg]
    mov ds, ax

    mov ax, 251Ch
    int 21h

    pop ds
    pop dx
    pop ax
    ret

TimerISR:
    inc word [cs:tick_count]
    jmp far [cs:old_timer_off]

WaitTick:
    push ax

    mov ax, [last_tick]

wtk_wait:
    cmp ax, [tick_count]
    je wtk_wait

    mov ax, [tick_count]
    mov [last_tick], ax

    pop ax
    ret

UpdateClock:
    push ax

    mov ax, [tick_count]
    sub ax, [second_base]

    cmp ax, TICKS_PER_SEC
    jb uc_end

    add word [second_base], TICKS_PER_SEC

    cmp word [time_left], 0
    je uc_end

    dec word [time_left]

uc_end:
    pop ax
    ret

; ==================================================
; MOVEMENT AND PHYSICS
; ==================================================

ResetMario:
    push ax

    mov word [hero_x], 32
    mov byte [hero_x_frac], 0

    mov word [hero_y], START_FEET_Y*256

    mov word [hero_vx], 0
    mov word [hero_vy], 0

    mov byte [on_ground], 1
    mov byte [facing], 1
    mov byte [form], 0
    mov byte [hp], 1

    mov word [invuln_timer], 0

    mov byte [stomp_chain], 0
    mov byte [jump_locked], 0
    mov byte [pose], 0
    mov byte [pit_dead], 0
    mov byte [flag_touched], 0
    mov byte [head_hit], 0

    mov word [camera_x], 0
    mov word [time_left], 300

    mov ax, [tick_count]
    mov [second_base], ax

    pop ax
    ret

GetHeight:
    mov ax, 16

    cmp byte [form], 1
    jne gh_end

    mov ax, 32

gh_end:
    ret

MoveMario:
    push ax

    mov ax, [hero_y]

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    mov [prev_feet_px], ax

    cmp word [invuln_timer], 0
    je mm_noblink

    dec word [invuln_timer]

mm_noblink:
    call ReadKeys
    call MoveSideways
    call MoveUpDown
    call SetPose
    call Anim_Update            ; [BONUS] advance the walk cycle

    pop ax
    ret

ReadKeys:
    push ax
    push bx

    mov bx, MAX_WALK

    cmp byte [key_table + SC_LSHIFT], 1
    jne rk_limit_set

    mov bx, MAX_RUN

rk_limit_set:
    mov al, [key_table + SC_RIGHT]
    mov ah, [key_table + SC_LEFT]

    cmp al, ah
    je rk_friction

    cmp al, 1
    je rk_right

    jmp rk_left

rk_right:
    mov byte [facing], 1

    mov ax, [hero_vx]

    cmp ax, 0
    jge rk_right_acc

    add ax, BRAKE_FORCE
    jmp rk_right_clamp

rk_right_acc:
    add ax, WALK_ACCEL

rk_right_clamp:
    cmp ax, bx
    jle rk_right_store

    mov ax, bx

rk_right_store:
    mov [hero_vx], ax
    jmp rk_jump

rk_left:
    mov byte [facing], 0

    mov ax, [hero_vx]

    cmp ax, 0
    jle rk_left_acc

    sub ax, BRAKE_FORCE
    jmp rk_left_clamp

rk_left_acc:
    sub ax, WALK_ACCEL

rk_left_clamp:
    neg bx

    cmp ax, bx
    jge rk_left_store

    mov ax, bx

rk_left_store:
    mov [hero_vx], ax
    jmp rk_jump

rk_friction:
    mov ax, [hero_vx]

    cmp ax, 0
    je rk_jump

    jl rk_fric_neg

    sub ax, FRICTION
    jge rk_fric_store

    xor ax, ax
    jmp rk_fric_store

rk_fric_neg:
    add ax, FRICTION
    jle rk_fric_store

    xor ax, ax

rk_fric_store:
    mov [hero_vx], ax

rk_jump:
    cmp byte [key_table + SC_SPACE], 1
    jne rk_space_up

    cmp byte [on_ground], 1
    jne rk_end

    cmp byte [jump_locked], 1
    je rk_end

    mov word [hero_vy], JUMP_START
    mov byte [on_ground], 0
    mov byte [jump_locked], 1
    call Sfx_Jump               ; [BONUS] jump sound

    jmp rk_end

rk_space_up:
    mov byte [jump_locked], 0

    cmp word [hero_vy], JUMP_CUTOFF
    jge rk_end

    mov word [hero_vy], JUMP_CUTOFF

rk_end:
    pop bx
    pop ax
    ret

SetPose:
    cmp byte [on_ground], 1
    jne sp_air

    cmp word [hero_vx], 0
    jne sp_run

    mov byte [pose], 0
    ret

sp_run:
    mov byte [pose], 1
    ret

sp_air:
    mov byte [pose], 2
    ret

MakeSuper:
    mov byte [form], 1
    mov byte [hp], 2
    ret

HurtMario:
    cmp word [invuln_timer], 0
    jne hu_safe

    cmp byte [hp], 2
    jne hu_dies

    mov byte [form], 0
    mov byte [hp], 1
    mov word [invuln_timer], INVULN_FRAMES

hu_safe:
    xor ax, ax
    ret

hu_dies:
    mov ax, 1
    ret

; ==================================================
; COLLISION MODULE
; ==================================================

IsSolid:
    push bp
    mov bp, sp

    push cx

    mov cx, [bp+6]
    push cx

    mov cx, [bp+4]
    push cx

    call TileAt

    pop cx

    cmp ax, 1
    jb is_no

    cmp ax, 10
    ja is_no

    mov ax, 1
    jmp is_end

is_no:
    xor ax, ax

is_end:
    pop bp
    ret 4

CheckBody:
    push bp
    mov bp, sp

    push dx

    mov ax, [bp+6]
    dec ax

    mov dx, [bp+8]
    push dx
    push ax

    call IsSolid

    cmp ax, 1
    je cb_solid

    mov ax, [bp+6]
    sub ax, 16

    mov dx, [bp+8]
    push dx
    push ax

    call IsSolid

    cmp ax, 1
    je cb_solid

    mov ax, [bp+6]
    sub ax, [bp+4]

    mov dx, [bp+8]
    push dx
    push ax

    call IsSolid
    jmp cb_end

cb_solid:
    mov ax, 1

cb_end:
    pop dx
    pop bp
    ret 6

MoveSideways:
    push ax
    push bx
    push dx

    mov ax, [hero_vx]

    cmp ax, 0
    jne ms_continue

    jmp near ms_end

ms_continue:
    mov dl, al

    sar ax, 1
    sar ax, 1
    sar ax, 1
    sar ax, 1
    sar ax, 1
    sar ax, 1
    sar ax, 1
    sar ax, 1

    add dl, [hero_x_frac]
    adc ax, 0

    add ax, [hero_x]

    mov [new_x], ax
    mov [new_frac], dl

    mov bx, ax

    cmp word [hero_vx], 0
    jg ms_right

    add bx, HITBOX_LEFT
    jmp ms_probe

ms_right:
    add bx, HITBOX_RIGHT

ms_probe:
    push bx

    mov ax, [hero_y]

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    push ax

    call GetHeight
    push ax

    call CheckBody

    cmp ax, 1
    je ms_wall

    mov ax, [new_x]
    mov [hero_x], ax

    mov al, [new_frac]
    mov [hero_x_frac], al

    jmp ms_end

ms_wall:
    sar bx, 1
    sar bx, 1
    sar bx, 1
    sar bx, 1

    cmp word [hero_vx], 0
    jg ms_wall_right

    inc bx

    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1

    sub bx, HITBOX_LEFT
    jmp ms_place

ms_wall_right:
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1

    sub bx, HITBOX_RIGHT + 1

ms_place:
    mov [hero_x], bx
    mov byte [hero_x_frac], 0
    mov word [hero_vx], 0

ms_end:
    pop dx
    pop bx
    pop ax
    ret

MoveUpDown:
    push ax
    push bx
    push cx
    push dx

    mov ax, [hero_vy]
    add ax, GRAVITY

    cmp ax, MAX_FALL
    jle mu_gravity_ok

    mov ax, MAX_FALL

mu_gravity_ok:
    mov [hero_vy], ax

    mov bx, [hero_y]
    add bx, ax

    mov [new_feet], bx

    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1

    call GetHeight
    mov cx, ax

    cmp word [hero_vy], 0
    jl mu_rising

    mov dx, [hero_x]
    add dx, HITBOX_LEFT

    push dx
    push bx

    call IsSolid

    cmp ax, 1
    je mu_landed

    mov dx, [hero_x]
    add dx, HITBOX_RIGHT

    push dx
    push bx

    call IsSolid

    cmp ax, 1
    je mu_landed

    mov ax, [new_feet]
    mov [hero_y], ax

    mov byte [on_ground], 0
    jmp mu_end

mu_landed:
    and bx, 0FFF0h

    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1

    mov [hero_y], bx
    mov word [hero_vy], 0

    mov byte [on_ground], 1
    mov byte [stomp_chain], 0

    jmp mu_end

mu_rising:
    mov byte [on_ground], 0

    sub bx, cx

    mov dx, [hero_x]
    add dx, HITBOX_LEFT

    push dx
    push bx

    call IsSolid

    cmp ax, 1
    je mu_head

    mov dx, [hero_x]
    add dx, HITBOX_RIGHT

    push dx
    push bx

    call IsSolid

    cmp ax, 1
    je mu_head

    mov ax, [new_feet]
    mov [hero_y], ax

    jmp mu_end

mu_head:
    mov byte [head_hit], 1

    mov ax, [hero_x]
    add ax, 8

    mov [head_hit_x], ax
    mov [head_hit_y], bx

    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1

    inc bx

    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1

    add bx, cx

    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1
    shl bx, 1

    mov [hero_y], bx
    mov word [hero_vy], 0

mu_end:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

CheckPit:
    push ax
    push bx

    call GetHeight
    mov bx, ax

    mov ax, [hero_y]

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    sub ax, bx

    cmp ax, PIT_Y
    jl cpit_end

    mov byte [pit_dead], 1

cpit_end:
    pop bx
    pop ax
    ret

CheckFlag:
    push ax
    push bx
    push cx
    push dx

    call GetHeight
    mov cx, ax

    mov bx, [hero_y]

    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1
    shr bx, 1

    mov dx, [hero_x]
    add dx, 8

    push dx

    mov ax, bx
    dec ax
    push ax

    call TileAt

    cmp ax, TILE_FLAG_POLE
    je cf_touch

    push dx

    mov ax, bx
    sub ax, 16
    push ax

    call TileAt

    cmp ax, TILE_FLAG_POLE
    je cf_touch

    push dx

    mov ax, bx
    sub ax, cx
    push ax

    call TileAt

    cmp ax, TILE_FLAG_POLE
    jne cf_end

cf_touch:
    mov byte [flag_touched], 1

    mov ax, bx
    dec ax

    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1

    mov [flag_row], ax

cf_end:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

Overlap:
    push bp
    mov bp, sp

    mov ax, [bp+18]
    add ax, [bp+14]
    cmp ax, [bp+10]
    jle ov_no

    mov ax, [bp+10]
    add ax, [bp+6]
    cmp ax, [bp+18]
    jle ov_no

    mov ax, [bp+16]
    add ax, [bp+12]
    cmp ax, [bp+8]
    jle ov_no

    mov ax, [bp+8]
    add ax, [bp+4]
    cmp ax, [bp+16]
    jle ov_no

    mov ax, 1
    jmp ov_end

ov_no:
    xor ax, ax

ov_end:
    pop bp
    ret 16

StompOrHurt:
    push bp
    mov bp, sp

    cmp word [hero_vy], 0
    jle sh_hurt

    mov ax, [bp+6]
    add ax, 8

    cmp [bp+4], ax
    jg sh_hurt

    mov ax, 1
    jmp sh_end

sh_hurt:
    xor ax, ax

sh_end:
    pop bp
    ret 4

StompBounce:
    mov word [hero_vy], STOMP_LOW

    cmp byte [key_table + SC_SPACE], 1
    jne sb_low

    mov word [hero_vy], STOMP_BOUNCE

sb_low:
    mov byte [on_ground], 0

    mov al, [stomp_chain]
    xor ah, ah

    cmp byte [stomp_chain], 11
    jae sb_end

    inc byte [stomp_chain]

sb_end:
    ret

; ==================================================
; CAMERA MODULE
; ==================================================

UpdateCamera:
    push ax

    mov ax, [hero_x]
    sub ax, [camera_x]

    cmp ax, CAMERA_FOLLOW
    jle cam_left_wall

    mov ax, [hero_x]
    sub ax, CAMERA_FOLLOW

    cmp ax, MAX_CAMERA
    jle cam_clamped

    mov ax, MAX_CAMERA

cam_clamped:
    cmp ax, [camera_x]
    jle cam_left_wall

    mov [camera_x], ax

cam_left_wall:
    mov ax, [camera_x]

    cmp [hero_x], ax
    jge cam_right_end

    mov [hero_x], ax
    mov byte [hero_x_frac], 0
    mov word [hero_vx], 0

cam_right_end:
    cmp word [hero_x], MAX_HERO_X
    jle cam_end

    mov word [hero_x], MAX_HERO_X
    mov byte [hero_x_frac], 0
    mov word [hero_vx], 0

cam_end:
    pop ax
    ret

; ==================================================
; MEMBER 3 : TEXT ENGINE (BIOS 8x8 font drawn in mode 13h)
; ==================================================

InitFont:
    push ax
    push bx
    push cx
    push dx
    push bp
    push es

    mov ax, 1130h
    mov bh, 3
    int 10h

    mov [font_seg], es
    mov [font_off], bp

    pop es
    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
    ret

BlockPlot:                      ; ES:BX = top-left, draws scale x scale block
    push ax
    push cx
    push di

    mov di, bx
    mov al, [text_color]
    mov cx, [text_scale]

bpl_row:
    push cx
    push di
    mov cx, [text_scale]
    cld
    rep stosb
    pop di
    add di, SCREEN_WIDTH
    pop cx
    loop bpl_row

    pop di
    pop cx
    pop ax
    ret

DrawChar:                       ; AL = ASCII char, uses text_x/y/color/scale
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es

    xor ah, ah
    and al, 7Fh
    mov cl, 3
    shl ax, cl
    add ax, [font_off]
    mov si, ax

    mov ax, [font_seg]
    mov bx, es
    mov ds, ax
    push cs
    pop es
    mov di, glyph_buf
    mov cx, 4
    cld
    rep movsw
    push cs
    pop ds
    mov es, bx

    mov ax, [text_y]
    mov bx, SCREEN_WIDTH
    mul bx
    add ax, [text_x]
    mov di, ax

    mov si, glyph_buf
    mov dh, 8

dch_row:
    mov dl, [si]
    inc si
    mov bx, di
    mov cx, 8

dch_col:
    test dl, 80h
    jz dch_skip
    call BlockPlot

dch_skip:
    shl dl, 1
    mov ax, [text_scale]
    add bx, ax
    loop dch_col

    mov cx, [text_scale]

dch_adv:
    add di, SCREEN_WIDTH
    loop dch_adv

    dec dh
    jnz dch_row

    pop es
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

DrawString:                     ; SI = zero-terminated string
    push ax
    push cx
    push si

dstr_loop:
    mov al, [si]
    or al, al
    jz dstr_done

    call DrawChar

    mov ax, [text_scale]
    mov cl, 3
    shl ax, cl
    add [text_x], ax
    inc si
    jmp dstr_loop

dstr_done:
    pop si
    pop cx
    pop ax
    ret

CenterX:                        ; SI = string -> text_x centred
    push ax
    push bx
    push cx
    push dx

    xor cx, cx
    mov bx, si

ctr_len:
    cmp byte [bx], 0
    je ctr_got
    inc bx
    inc cx
    jmp ctr_len

ctr_got:
    mov ax, cx
    mov cl, 3
    shl ax, cl
    mul word [text_scale]
    mov bx, SCREEN_WIDTH
    sub bx, ax
    shr bx, 1
    mov [text_x], bx

    pop dx
    pop cx
    pop bx
    pop ax
    ret

DrawStringC:
    call CenterX
    call DrawString
    ret

DrawStringShadow:
    push ax
    call CenterX

    mov ax, [text_x]
    mov [t_x], ax
    mov al, [text_color]
    mov [t_col], al

    mov byte [text_color], 0
    add word [text_x], 2
    add word [text_y], 2
    call DrawString

    sub word [text_y], 2
    mov ax, [t_x]
    mov [text_x], ax
    mov al, [t_col]
    mov [text_color], al
    call DrawString

    pop ax
    ret

NumToStr:                       ; AX = value, CX = digits (1..6) -> num_buf
    push ax
    push bx
    push cx
    push dx
    push di

    mov di, num_buf
    add di, cx
    mov byte [di], 0
    dec di
    mov bx, 10

nts_loop:
    xor dx, dx
    div bx
    add dl, '0'
    mov [di], dl
    dec di
    loop nts_loop

    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

DrawNumber:                     ; AX = value, CX = digits, text_x/y/color set
    push si
    call NumToStr
    mov si, num_buf
    call DrawString
    pop si
    ret

ScoreToStr:                     ; 32-bit score -> 6 digits in num_buf
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov ax, [score_lo]
    mov dx, [score_hi]
    mov di, num_buf + 5
    mov byte [num_buf + 6], 0
    mov cx, 6

sts_loop:
    mov si, ax
    mov ax, dx
    xor dx, dx
    mov bx, 10
    div bx
    xchg ax, si
    div bx
    add dl, '0'
    mov [di], dl
    dec di
    mov dx, si
    loop sts_loop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

DrawScoreAt:                    ; draws score digits at text_x/text_y
    push si
    call ScoreToStr
    mov si, num_buf
    call DrawString
    pop si
    ret

; ==================================================
; MEMBER 3 : GENERIC SPRITE DRAWING (any 16x16 sprite, flip)
; ==================================================

DrawSpriteP:                    ; SI = sprite, sprite_x/y, spr_flip
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov word [sprite_row], 0

dsp_row:
    mov ax, [sprite_y]
    add ax, [sprite_row]
    cmp ax, 0
    jl dsp_next_row
    cmp ax, SCREEN_HEIGHT
    jge dsp_next_row

    mov bx, SCREEN_WIDTH
    mul bx
    mov dx, ax
    xor cx, cx

dsp_col:
    mov bx, cx
    cmp byte [spr_flip], 0
    je dsp_noflip
    mov bx, 15
    sub bx, cx

dsp_noflip:
    mov al, [si + bx]
    or al, al
    jz dsp_next_col

    mov bx, [sprite_x]
    add bx, cx
    cmp bx, 0
    jl dsp_next_col
    cmp bx, SCREEN_WIDTH
    jge dsp_next_col

    add bx, dx
    mov di, bx
    mov [es:di], al

dsp_next_col:
    inc cx
    cmp cx, 16
    jl dsp_col

dsp_next_row:
    add si, 16
    inc word [sprite_row]
    cmp word [sprite_row], 16
    jl dsp_row

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ==================================================
; MEMBER 3 : KEY HELPERS (edge detection)
; ==================================================

EdgeKey:                        ; BL = scancode -> AL = 1 on a fresh press
    push bx
    xor bh, bh
    mov al, [key_table + bx]
    mov ah, [key_prev + bx]
    xor ah, 1
    and al, ah
    pop bx
    ret

SyncKeys:
    push ax
    push cx
    push si
    push di
    push es

    push cs
    pop es
    mov si, key_table
    mov di, key_prev
    mov cx, 64
    cld
    rep movsw

    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

; ==================================================
; MEMBER 3 : TITLE SCREEN
; ==================================================

DrawBrickBorder:
    push ax
    push cx

mov word [rect_x], 0
mov word [rect_y], 0
mov word [rect_w], 320
mov word [rect_h], 8
mov byte [rect_color], 6
call FillRect
mov word [rect_x], 0
mov word [rect_y], 192
mov word [rect_w], 320
mov word [rect_h], 8
mov byte [rect_color], 6
call FillRect
mov word [rect_x], 0
mov word [rect_y], 0
mov word [rect_w], 8
mov word [rect_h], 200
mov byte [rect_color], 6
call FillRect
mov word [rect_x], 312
mov word [rect_y], 0
mov word [rect_w], 8
mov word [rect_h], 200
mov byte [rect_color], 6
call FillRect

    mov cx, 20
    xor ax, ax
dbb_vert:
    mov [t_x], ax
    mov [rect_x], ax
    mov word [rect_y], 0
    mov word [rect_w], 1
    mov word [rect_h], 8
    mov byte [rect_color], 0
    call FillRect
    mov word [rect_y], 192
    call FillRect
    mov ax, [t_x]
    add ax, 16
    loop dbb_vert

mov word [rect_x], 0
mov word [rect_y], 7
mov word [rect_w], 320
mov word [rect_h], 1
mov byte [rect_color], 0
call FillRect
mov word [rect_x], 0
mov word [rect_y], 192
mov word [rect_w], 320
mov word [rect_h], 1
mov byte [rect_color], 0
call FillRect

    mov cx, 25
    xor ax, ax
dbb_side:
    mov [t_x], ax
    mov [rect_y], ax
    mov word [rect_x], 0
    mov word [rect_w], 8
    mov word [rect_h], 1
    mov byte [rect_color], 0
    call FillRect
    mov word [rect_x], 312
    call FillRect
    mov ax, [t_x]
    add ax, 8
    loop dbb_side

    pop cx
    pop ax
    ret

DrawMenuItem:                   ; SI = label, BL = item index, text_y set
    push ax
    mov byte [text_color], 15
    mov al, ' '
    cmp [menu_sel], bl
    jne dmi_draw
    mov byte [text_color], 14
    mov al, '>'
dmi_draw:
    mov word [text_x], 64
    call DrawChar
    mov word [text_x], 96
    call DrawString
    pop ax
    ret

RenderTitle:
    push ax
    push bx
    push si
    push es

    mov ax, [buffer_seg]
    mov es, ax

    mov al, 9
    call ClearBuffer
    call DrawBrickBorder

mov word [rect_x], 8
mov word [rect_y], 154
mov word [rect_w], 304
mov word [rect_h], 38
mov byte [rect_color], 6
call FillRect
mov word [rect_x], 8
mov word [rect_y], 150
mov word [rect_w], 304
mov word [rect_h], 4
mov byte [rect_color], 2
call FillRect

    mov word [sprite_x], 28
    mov word [sprite_y], 134
    call DrawSprite

    mov si, spr_goomba
    mov word [sprite_x], 276
    mov word [sprite_y], 134
    mov byte [spr_flip], 0
    call DrawSpriteP

    mov word [text_scale], 3
mov word [text_y], 22
mov byte [text_color], 12
mov si, str_title
call DrawStringShadow

    mov word [text_scale], 2
mov word [text_y], 58
mov byte [text_color], 15
mov si, str_engine
call DrawStringC

mov word [rect_x], 52
mov word [rect_y], 84
mov word [rect_w], 216
mov word [rect_h], 60
mov byte [rect_color], 15
call FillRect
mov word [rect_x], 54
mov word [rect_y], 86
mov word [rect_w], 212
mov word [rect_h], 56
mov byte [rect_color], 0
call FillRect

    mov word [text_scale], 2
    mov word [text_y], 94
    mov si, str_item0
    xor bl, bl
    call DrawMenuItem

    mov word [text_y], 118
    mov si, str_item1
    mov bl, 1
    call DrawMenuItem

    mov word [text_scale], 1
mov word [text_y], 158
mov byte [text_color], 15
mov si, str_group
call DrawStringC
mov word [text_y], 170
mov byte [text_color], 14
mov si, str_help1
call DrawStringC
mov word [text_y], 180
mov byte [text_color], 14
mov si, str_help2
call DrawStringC

    call CopyBuffer

    pop es
    pop si
    pop bx
    pop ax
    ret

; ==================================================
; MEMBER 3 : GAME OVER / LEVEL CLEAR / LIFE LOST SCREENS
; ==================================================

DrawFrameBox:                   ; AL = colour of the border
    push ax
    mov [rect_color], al
    mov word [rect_x], 24
    mov word [rect_y], 22
    mov word [rect_w], 272
    mov word [rect_h], 3
    call FillRect
    mov word [rect_y], 179
    call FillRect
    mov word [rect_y], 22
    mov word [rect_w], 3
    mov word [rect_h], 160
    call FillRect
    mov word [rect_x], 293
    call FillRect
    pop ax
    ret

DrawStatsLine:                  ; coins + time, text_y must be set
    push ax
    push cx
    mov word [text_scale], 1
    mov byte [text_color], 14
    mov word [text_x], 84
    mov si, str_coins_c
    call DrawString
    mov al, [coins]
    xor ah, ah
    mov cx, 2
    mov word [text_x], 140
    call DrawNumber

    mov word [text_x], 184
    mov si, str_time_c
    call DrawString
    mov ax, [time_left]
    mov cx, 3
    mov word [text_x], 232
    call DrawNumber
    pop cx
    pop ax
    ret

RenderGameOver:
    push ax
    push cx
    push si
    push es

    mov ax, [buffer_seg]
    mov es, ax
    xor al, al
    call ClearBuffer

    mov al, 4
    call DrawFrameBox

    mov word [text_scale], 3
mov word [text_y], 46
mov byte [text_color], 12
mov si, str_gameover
call DrawStringShadow

    mov word [text_scale], 2
mov word [text_x], 56
mov word [text_y], 94
mov byte [text_color], 15
mov si, str_final
call DrawString
    mov word [text_x], 168
    call DrawScoreAt

    mov word [text_y], 126
    call DrawStatsLine

    mov word [text_scale], 1
mov word [text_y], 152
mov byte [text_color], 10
mov si, str_press_enter
call DrawStringC
mov word [text_y], 168
mov byte [text_color], 10
mov si, str_press_r
call DrawStringC

    call CopyBuffer

    pop es
    pop si
    pop cx
    pop ax
    ret

RenderClear:
    push ax
    push cx
    push si
    push es

    mov ax, [buffer_seg]
    mov es, ax
    xor al, al
    call ClearBuffer

    mov al, 2
    call DrawFrameBox

    mov word [text_scale], 2
mov word [text_y], 40
mov byte [text_color], 14
mov si, str_clear
call DrawStringShadow

mov word [text_x], 56
mov word [text_y], 86
mov byte [text_color], 15
mov si, str_final
call DrawString
    mov word [text_x], 168
    call DrawScoreAt

    mov word [text_y], 120
    call DrawStatsLine

    cmp word [time_left], 0
    jne rc_draw
    mov word [text_scale], 1
mov word [text_y], 150
mov byte [text_color], 10
mov si, str_press_enter
call DrawStringC
mov word [text_y], 166
mov byte [text_color], 10
mov si, str_press_r
call DrawStringC

rc_draw:
    call CopyBuffer

    pop es
    pop si
    pop cx
    pop ax
    ret

RenderLifeLost:
    push ax
    push cx
    push si
    push es

    mov ax, [buffer_seg]
    mov es, ax
    xor al, al
    call ClearBuffer

    mov word [text_scale], 2
mov word [text_y], 56
mov byte [text_color], 15
mov si, str_world
call DrawStringC

    mov word [sprite_x], 124
    mov word [sprite_y], 92
    call DrawSprite

    mov word [text_x], 156
    mov word [text_y], 94
    mov byte [text_color], 15
    mov al, 'x'
    call DrawChar

    mov al, [lives]
    xor ah, ah
    mov cx, 2
    mov word [text_x], 180
    call DrawNumber

    mov word [text_scale], 1
mov word [text_y], 140
mov byte [text_color], 14
mov si, str_getready
call DrawStringC

    call CopyBuffer

    pop es
    pop si
    pop cx
    pop ax
    ret

; ==================================================
; MEMBER 3 : GAME STATE MACHINE
; ==================================================

; ==================================================
; UpdateState
; Purpose  : Runs the handler of the current game state through a
;            jump table indexed by [game_state].
; Inputs   : [game_state] (0..ST_GAMEOVER)
; Outputs  : none (the handler changes game variables)
; Changes  : none (BX preserved)
; ==================================================
UpdateState:
    push bx

    xor bh, bh
    mov bl, [game_state]
    cmp bl, ST_GAMEOVER
    ja us_done                      ; invalid state: do nothing

    shl bx, 1                       ; word table index
    call word [state_table + bx]    ; indirect call through the table

us_done:
    pop bx
    ret

; jump table: order must match ST_TITLE .. ST_GAMEOVER
state_table:
    dw StateTitle
    dw StatePlaying
    dw StatePause
    dw StateDying
    dw StateLifeLost
    dw StateFlag
    dw StateClear
    dw StateGameOver

StateTitle:
    call RenderTitle

    mov bl, SC_UP
    call EdgeKey
    cmp al, 1
    jne stt_1
    mov byte [menu_sel], 0
stt_1:
    mov bl, SC_DOWN
    call EdgeKey
    cmp al, 1
    jne stt_2
    mov byte [menu_sel], 1
stt_2:
    mov bl, SC_ENTER
    call EdgeKey
    cmp al, 1
    je stt_choose

    mov bl, SC_SPACE
    call EdgeKey
    cmp al, 1
    je stt_choose

    mov bl, SC_ESC
    call EdgeKey
    cmp al, 1
    jne stt_end
    mov byte [quit_flag], 1
stt_end:
    ret

stt_choose:
    cmp byte [menu_sel], 0
    jne stt_exit
    call NewGame
    ret
stt_exit:
    mov byte [quit_flag], 1
    ret

NewGame:
    mov byte [lives], START_LIVES
    mov byte [coins], 0
    mov word [score_lo], 0
    mov word [score_hi], 0
    call Level_NewGame          ; [BONUS] a new game starts at level 1
    call StartLevel
    mov byte [game_state], ST_PLAY
    ret

StartLevel:
    call ResetMap
    call SetupLevel
    call Level_Load             ; [BONUS] load data of the current level
    call ResetMario
    call InitEnemies
    call InitCoins

    mov word [used_count], 0
    mov byte [mush_on], 0
    mov byte [pop_on], 0
    mov word [flag_y], FLAG_START_Y
    mov word [state_timer], 0
    ret

SetupLevel:
    push ax
    push bx
    push si

    mov si, level_extras

sl_loop:
    lodsw
    cmp ax, 0FFFFh
    je sl_done
    mov bx, ax
    lodsb
    mov [original_map + bx], al
    mov [working_map + bx], al
    jmp sl_loop

sl_done:
    pop si
    pop bx
    pop ax
    ret

InitCoins:
    push bx
    xor bx, bx
ic_loop:
    mov byte [coin_got + bx], 0
    inc bx
    cmp bx, COIN_MAX
    jl ic_loop
    pop bx
    ret

InitEnemies:
    push ax
    push bx
    push si

    xor bx, bx
ie_loop:
    mov al, [init_en_type + bx]
    mov [en_type + bx], al
    mov byte [en_state + bx], EN_WAIT
    mov byte [en_timer + bx], 0
    mov byte [en_dir + bx], 0FFh
    mov si, bx
    shl si, 1
    mov ax, [init_en_x + si]
    mov [en_x + si], ax
    inc bx
    cmp bx, EN_MAX
    jl ie_loop

    pop si
    pop bx
    pop ax
    ret

; ---------------------------------------------------------------
StatePlaying:
    mov bl, SC_P
    call EdgeKey
    cmp al, 1
    jne spl_nopause
    mov byte [game_state], ST_PAUSE
    ret

spl_nopause:
    mov bl, SC_ESC
    call EdgeKey
    cmp al, 1
    jne spl_run
    mov byte [game_state], ST_TITLE
    mov byte [menu_sel], 0
    ret

spl_run:
    call MoveMario
    call UpdateCamera
    call UpdateClock
    call CheckPit

    cmp byte [pit_dead], 1
    jne spl_notpit
    call StartDeath
    jmp spl_render

spl_notpit:
    cmp word [time_left], 0
    jne spl_timeok
    call StartDeath
    jmp spl_render

spl_timeok:
    call HandleHeadHit
    call UpdateEnemies
    call UpdateMushroom
    call UpdatePop
    call CheckEnemies

    cmp byte [game_state], ST_PLAY
    jne spl_render

    call CheckCoins
    call CheckFlag

    cmp byte [flag_touched], 1
    jne spl_render
    call StartFlag

spl_render:
    call RenderGame
    ret

StatePause:
    mov ax, [tick_count]
    mov [second_base], ax

    call RenderGame

    mov bl, SC_ESC              ; Esc while paused -> back to title
    call EdgeKey
    cmp al, 1
    jne stp_check_p
    mov byte [game_state], ST_TITLE
    mov byte [menu_sel], 0
    ret

stp_check_p:
    mov bl, SC_P
    call EdgeKey
    cmp al, 1
    jne stp_end
    mov byte [game_state], ST_PLAY
stp_end:
    ret

StartDeath:
    push ax
    mov byte [game_state], ST_DYING
    mov word [state_timer], 0

    mov ax, [hero_y]
    mov al, ah
    xor ah, ah
    sub ax, 16
    mov [death_y], ax
    mov word [death_vy], -10

    cmp byte [pit_dead], 1
    jne sdt_end
    mov word [death_vy], 0
sdt_end:
    pop ax
    ret

StateDying:
    mov ax, [death_y]
    add ax, [death_vy]
    mov [death_y], ax
    inc word [death_vy]

    inc word [state_timer]
    cmp word [state_timer], 70
    jb sdy_render

    dec byte [lives]
    jz sdy_over
    mov byte [game_state], ST_LIFELOST
    mov word [state_timer], 0
    ret

sdy_over:
    mov byte [game_state], ST_GAMEOVER
    call Sfx_GameOver           ; [BONUS] game over tune
    ret

sdy_render:
    call RenderGame
    ret

StateLifeLost:
    inc word [state_timer]
    call RenderLifeLost

    cmp word [state_timer], 75
    jb stl_end
    call StartLevel
    mov byte [game_state], ST_PLAY
stl_end:
    ret

StartFlag:
    mov byte [game_state], ST_FLAG
    mov word [hero_x], 896
    mov byte [hero_x_frac], 0
    mov word [hero_vx], 0
    mov word [hero_vy], 0
    mov byte [facing], 1
    mov word [flag_y], FLAG_START_Y
    mov word [state_timer], 0
    call AddFlagScore               ; points depend on the height of contact
    ret

StateFlag:
    mov ax, [hero_y]
    add ax, 512
    cmp ax, START_FEET_Y*256
    jbe stf_store
    mov ax, START_FEET_Y*256
stf_store:
    mov [hero_y], ax

    cmp word [flag_y], FLAG_END_Y
    jge stf_noflag
    add word [flag_y], 3
stf_noflag:
    cmp ax, START_FEET_Y*256
    jne stf_render

    inc word [state_timer]
    cmp word [state_timer], 40
    jb stf_render
    mov byte [game_state], ST_CLEAR
    ret

stf_render:
    call RenderGame
    ret

; ==================================================
; StateClear
; Purpose  : Level Complete screen. Converts the remaining time
;            into score (50 points per second, 4 seconds per frame
;            so the count-up is visible), then draws the screen.
;            Keys are accepted only after the time reaches 0.
; Inputs   : [time_left]
; Outputs  : score increased, time_left counted down
; Changes  : AX, CX
; ==================================================
StateClear:
    mov cx, 4
stc_bonus:
    cmp word [time_left], 0
    je stc_keys
    dec word [time_left]
    mov ax, 50                      ; 50 points per second left
    call AddScore
    loop stc_bonus

stc_keys:
    call Level_ClearHook        ; [BONUS] after level 1: go on to level 2
    jc stc_end                  ; [BONUS] CF=1: the hook handled this frame
    call RenderClear

    cmp word [time_left], 0
    jne stc_end
    jmp GameEndKeys

stc_end:
    ret

StateGameOver:
    call RenderGameOver

GameEndKeys:
    mov bl, SC_ENTER
    call EdgeKey
    cmp al, 1
    jne gek_1
    mov byte [game_state], ST_TITLE
    mov byte [menu_sel], 0
    ret
gek_1:
    mov bl, SC_R
    call EdgeKey
    cmp al, 1
    jne gek_end
    call NewGame
gek_end:
    ret

; ==================================================
; MEMBER 3 : SCORE / COINS
; ==================================================

; ==================================================
; AddFlagScore
; Purpose  : Adds the flag-pole points according to the map row
;            where Mario's feet touched the pole (Section 5.4):
;            rows 2-3 = 5000, row 4 = 2000, row 5 = 800,
;            rows 6-7 = 400, row 8 and below = 100.
; Inputs   : [flag_row] (set by CheckFlag)
; Outputs  : score updated through AddScore
; Changes  : none (AX preserved)
; ==================================================
AddFlagScore:
    push ax

    mov ax, 5000
    cmp word [flag_row], 3
    jbe afs_add

    mov ax, 2000
    cmp word [flag_row], 4
    je afs_add

    mov ax, 800
    cmp word [flag_row], 5
    je afs_add

    mov ax, 400
    cmp word [flag_row], 7
    jbe afs_add

    mov ax, 100

afs_add:
    call AddScore

    pop ax
    ret

; ==================================================
; AddScore
; Purpose  : Adds points to the 32-bit score (ADD/ADC) and clamps
;            it to the maximum of 999,999 (000F423Fh).
; Inputs   : AX = points to add
; Outputs  : [score_hi]:[score_lo] updated
; Changes  : flags only
; ==================================================
AddScore:
    add [score_lo], ax
    adc word [score_hi], 0

    cmp word [score_hi], 0Fh
    jb as_done                      ; below 0F0000h, fine
    ja as_clamp                     ; far above the limit
    cmp word [score_lo], 423Fh
    jbe as_done

as_clamp:
    mov word [score_hi], 0Fh
    mov word [score_lo], 423Fh

as_done:
    ret

AddCoin:
    call Sfx_Coin               ; [BONUS] coin sound (loose coins and ? blocks)
    inc byte [coins]
    cmp byte [coins], 100
    jb adc_end
    mov byte [coins], 0
    cmp byte [lives], 99
    jae adc_end
    inc byte [lives]
adc_end:
    ret

CheckCoins:
    push ax
    push bx
    push si

    call CalcMarioBox
    xor bx, bx

cc_loop:
    cmp byte [coin_got + bx], 0
    jne cc_next

    mov si, bx
    shl si, 1

    mov ax, [coin_x + si]
    add ax, 3
    mov [o_l], ax
    add ax, 10
    mov [o_r], ax

    mov ax, [coin_y + si]
    add ax, 2
    mov [o_t], ax
    add ax, 12
    mov [o_b], ax

    call BoxHit
    cmp al, 1
    jne cc_next

    mov byte [coin_got + bx], 1
    call AddCoin
    mov ax, 200
    call AddScore

cc_next:
    inc bx
    cmp bx, COIN_MAX
    jl cc_loop

    pop si
    pop bx
    pop ax
    ret

; ==================================================
; MEMBER 3 : BOXES
; ==================================================

CalcMarioBox:
    push ax

    mov ax, [hero_x]
    add ax, HITBOX_LEFT
    mov [m_l], ax

    mov ax, [hero_x]
    add ax, HITBOX_RIGHT + 1
    mov [m_r], ax

    mov ax, [hero_y]
    mov al, ah
    xor ah, ah
    mov [m_b], ax

    call GetHeight
    neg ax
    add ax, [m_b]
    mov [m_t], ax

    pop ax
    ret

BoxHit:                         ; object box o_* vs Mario box -> AL = 1 / 0
    mov ax, [m_l]
    cmp ax, [o_r]
    jge bh_no
    mov ax, [o_l]
    cmp ax, [m_r]
    jge bh_no
    mov ax, [m_t]
    cmp ax, [o_b]
    jge bh_no
    mov ax, [o_t]
    cmp ax, [m_b]
    jge bh_no
    mov al, 1
    ret
bh_no:
    xor al, al
    ret

; ==================================================
; MEMBER 3 : ENEMIES (Goomba, Koopa, shells)
; ==================================================

LoadEnemy:                      ; BX = index -> e_* variables
    push ax
    push si

    mov al, [en_type + bx]
    mov [e_type], al
    mov al, [en_state + bx]
    mov [e_state], al
    mov al, [en_timer + bx]
    mov [e_timer], al
    mov al, [en_dir + bx]
    cbw
    mov [e_dir], ax
    mov si, bx
    shl si, 1
    mov ax, [en_x + si]
    mov [e_x], ax

    pop si
    pop ax
    ret

StoreEnemy:                     ; e_* variables -> BX = index
    push ax
    push si

    mov al, [e_state]
    mov [en_state + bx], al
    mov al, [e_timer]
    mov [en_timer + bx], al
    mov ax, [e_dir]
    mov [en_dir + bx], al
    mov si, bx
    shl si, 1
    mov ax, [e_x]
    mov [en_x + si], ax

    pop si
    pop ax
    ret

UpdateEnemies:
    push ax
    push bx

    xor bx, bx
ue_loop:
    mov [cur_en], bx
    call LoadEnemy
    call EnemyStep
    mov bx, [cur_en]
    call StoreEnemy
    inc bx
    cmp bx, EN_MAX
    jl ue_loop

    pop bx
    pop ax
    ret

EnemyStep:
    push ax

    mov al, [e_state]

    cmp al, EN_WAIT
    jne est_1
    mov ax, [e_x]
    sub ax, [camera_x]
    cmp ax, 340
    jge est_end
    mov byte [e_state], EN_WALK
    jmp est_end

est_1:
    cmp al, EN_WALK
    jne est_2
    mov word [t_speed], 1
    mov byte [t_mode], 0
    call EnemyMove
    jmp est_end

est_2:
    cmp al, EN_SQUISH
    jne est_3
    dec byte [e_timer]
    jnz est_end
    mov byte [e_state], EN_NONE
    jmp est_end

est_3:
    cmp al, EN_SHELL
    jne est_4
    cmp byte [e_timer], 0
    je est_end
    dec byte [e_timer]
    jmp est_end

est_4:
    cmp al, EN_SLIDE
    jne est_end
    mov word [t_speed], 3           ; shell slide speed = 3 px/frame
    mov byte [t_mode], 1
    call EnemyMove
    call ShellKills
    cmp byte [e_timer], 0
    je est_end
    dec byte [e_timer]

est_end:
    pop ax
    ret

EnemyMove:                      ; walk / slide with wall + ledge detection
    push ax
    push bx
    push dx

    mov ax, [e_dir]
    imul word [t_speed]
    add ax, [e_x]
    mov [t_nx], ax

    mov bx, ax
    cmp word [e_dir], 0
    jl em_probe
    add bx, 15

em_probe:
    push bx
    mov ax, EN_FEET - 8
    push ax
    call TileAt
    cmp ax, 1
    jb em_nowall
    cmp ax, 10
    ja em_nowall
    jmp em_turn

em_nowall:
    push bx
    mov ax, EN_FEET + 1
    push ax
    call TileAt
    cmp ax, 1
    jb em_nofloor
    cmp ax, 10
    ja em_nofloor

    mov ax, [t_nx]
    mov [e_x], ax
    jmp em_end

em_nofloor:
    cmp byte [t_mode], 0
    je em_turn
    mov byte [e_state], EN_NONE
    jmp em_end

em_turn:
    neg word [e_dir]

em_end:
    pop dx
    pop bx
    pop ax
    ret

ShellKills:                     ; sliding shell destroys walking enemies
    push ax
    push bx
    push si

    xor bx, bx
sk_loop:
    cmp bx, [cur_en]
    je sk_next
    cmp byte [en_state + bx], EN_WALK
    jne sk_next

    mov si, bx
    shl si, 1
    mov ax, [en_x + si]
    sub ax, [e_x]
    jge sk_pos
    neg ax
sk_pos:
    cmp ax, 14
    jge sk_next

    mov byte [en_state + bx], EN_NONE
    mov ax, 500                     ; shell kill = +500 each
    call AddScore

sk_next:
    inc bx
    cmp bx, EN_MAX
    jl sk_loop

    pop si
    pop bx
    pop ax
    ret

CheckEnemies:                   ; Mario against every active enemy
    push ax
    push bx

    call CalcMarioBox
    xor bx, bx

ce_loop:
    mov [cur_en], bx
    mov al, [en_state + bx]
    cmp al, EN_WALK
    je ce_active
    cmp al, EN_SHELL
    je ce_active
    cmp al, EN_SLIDE
    je ce_active
    jmp ce_next

ce_active:
    call LoadEnemy

    mov ax, [e_x]
    add ax, 2
    mov [o_l], ax
    add ax, 12
    mov [o_r], ax
    mov word [o_t], EN_FEET - 14
    mov word [o_b], EN_FEET

    call BoxHit
    cmp al, 1
    jne ce_next

    call EnemyHitMario
    mov bx, [cur_en]
    call StoreEnemy

    cmp byte [game_state], ST_PLAY
    jne ce_done

ce_next:
    mov bx, [cur_en]
    inc bx
    cmp bx, EN_MAX
    jl ce_loop

ce_done:
    pop bx
    pop ax
    ret

EnemyHitMario:
    cmp byte [e_state], EN_SHELL
    jne ehm_moving
    call KickShell
    ret

ehm_moving:
    mov ax, EN_FEET - 14
    push ax
    mov ax, [m_b]
    push ax
    call StompOrHurt
    cmp ax, 1
    jne ehm_nostomp

    call StompPoints                ; points from the stomp-chain table
    call StompBounce
    call Sfx_Stomp              ; [BONUS] stomp sound

    cmp byte [e_state], EN_SLIDE
    jne ehm_walkstomp
    mov byte [e_state], EN_SHELL
    mov byte [e_timer], 12
    ret

ehm_walkstomp:
    cmp byte [e_type], 0
    jne ehm_koopa
    mov byte [e_state], EN_SQUISH
    mov byte [e_timer], 20
    ret

ehm_koopa:
    mov byte [e_state], EN_SHELL
    mov byte [e_timer], 12
    ret

ehm_nostomp:
    cmp byte [e_state], EN_SLIDE
    jne ehm_hurt
    cmp byte [e_timer], 0
    jne ehm_end

ehm_hurt:
    call HurtMario
    cmp ax, 1
    jne ehm_end
    call StartDeath

ehm_end:
    ret

; ==================================================
; StompPoints
; Purpose  : Awards points for a stomp using the stomp-chain
;            word table. Stomp no. 11 and later give a 1-UP
;            (lives never exceed 99) instead of points.
; Inputs   : [stomp_chain] (0 = first stomp of this jump)
; Outputs  : score or lives updated
; Changes  : none (AX, BX preserved)
; ==================================================
StompPoints:
    push ax
    push bx

    mov bl, [stomp_chain]
    xor bh, bh
    cmp bx, 10                      ; index 10 = stomp number 11
    jae spts_oneup

    shl bx, 1                       ; word table index
    mov ax, [stomp_table + bx]
    call AddScore
    jmp spts_done

spts_oneup:
    cmp byte [lives], 99
    jae spts_done
    inc byte [lives]

spts_done:
    pop bx
    pop ax
    ret

KickShell:
    cmp byte [e_timer], 0
    jne ks_end

    mov byte [e_state], EN_SLIDE
    mov byte [e_timer], 15

    mov ax, [hero_x]
    cmp ax, [e_x]
    jl ks_right
    mov word [e_dir], -1
    jmp ks_score
ks_right:
    mov word [e_dir], 1
ks_score:
    mov ax, 400
    call AddScore
ks_end:
    ret

; ==================================================
; MEMBER 3 : BLOCKS, MUSHROOM, COIN POP
; ==================================================

HandleHeadHit:
    push ax
    push cx
    push si

    cmp byte [head_hit], 1
    jne hh_end
    mov byte [head_hit], 0

    mov ax, [head_hit_y]
    cmp ax, 192
    jae hh_end
    mov cl, 4
    shr ax, cl
    mov [hh_row], ax

    mov si, hh_offsets
    mov cx, 3

hh_loop:
    push cx
    push si
    mov ax, [head_hit_x]
    add ax, [si]
    call HHTry
    pop si
    pop cx
    cmp al, 1
    je hh_end
    add si, 2
    loop hh_loop

hh_end:
    pop si
    pop cx
    pop ax
    ret

HHTry:                          ; AX = x pixel, hh_row set -> AL = 1 if handled
    push bx
    push cx
    push dx
    push si

    cmp ax, LEVEL_W_PIX
jb percent_removed_1
jmp hht_no
percent_removed_1:
    mov cl, 4
    shr ax, cl
    mov [hh_col], ax

    mov ax, [hh_row]
    mov dx, MAP_WIDTH
    mul dx
    add ax, [hh_col]
    mov [hh_idx], ax
    mov bx, ax

    mov al, [working_map + bx]
    cmp al, TILE_BRICK
    je hht_brick
    cmp al, TILE_QUESTION
    je hht_q
    jmp hht_no

hht_brick:
    cmp byte [form], 1
    jne hht_yes
    mov byte [working_map + bx], TILE_EMPTY
    mov ax, 50
    call AddScore
    jmp hht_yes

hht_q:
    mov byte [working_map + bx], TILE_USED

    cmp word [used_count], 16
    jae hht_content
    mov si, [used_count]
    shl si, 1
    mov ax, [hh_idx]
    mov [used_list + si], ax
    inc word [used_count]

hht_content:
    call FindContent
    cmp al, 1
    jne hht_coin
    call SpawnMushroom
    jmp hht_yes

hht_coin:
    call AddCoin
    mov ax, 200
    call AddScore
    call StartPop

hht_yes:
    mov al, 1
    jmp hht_out

hht_no:
    xor al, al

hht_out:
    pop si
    pop dx
    pop cx
    pop bx
    ret

FindContent:                    ; hh_idx -> AL (0 coin, 1 mushroom)
    push si
    mov si, qb_table

fc_loop:
    mov ax, [si]
    cmp ax, 0FFFFh
    je fc_default
    cmp ax, [hh_idx]
    je fc_found
    add si, 3
    jmp fc_loop

fc_found:
    mov al, [si + 2]
    jmp fc_out

fc_default:
    xor al, al

fc_out:
    pop si
    ret

SpawnMushroom:
    push ax
    push cx

    mov cl, 4
    mov ax, [hh_col]
    shl ax, cl
    mov [mush_x], ax

    mov ax, [hh_row]
    shl ax, cl
    mov [mush_top], ax
    add ax, 16
    mov [mush_y], ax

    mov word [mush_dir], 1
    mov byte [mush_rise], 1
    mov byte [mush_on], 1

    pop cx
    pop ax
    ret

StartPop:
    push ax
    push cx

    mov cl, 4
    mov ax, [hh_col]
    shl ax, cl
    mov [pop_x], ax

    mov ax, [hh_row]
    shl ax, cl
    sub ax, 16
    mov [pop_y], ax

    mov byte [pop_t], 0
    mov byte [pop_on], 1

    pop cx
    pop ax
    ret

UpdatePop:
    cmp byte [pop_on], 0
    je upp_end
    sub word [pop_y], 3
    inc byte [pop_t]
    cmp byte [pop_t], 14
    jb upp_end
    mov byte [pop_on], 0
upp_end:
    ret

UpdateMushroom:
    push ax
    push bx

    cmp byte [mush_on], 0
jne percent_removed_2
jmp um_end
percent_removed_2:

    cmp byte [mush_rise], 0
je percent_removed_3
jmp um_rising
percent_removed_3:

    ; --- horizontal move (2 px / frame) ---
    mov ax, [mush_dir]
    shl ax, 1
    add ax, [mush_x]
    mov [t_nx], ax

    mov bx, ax
    cmp word [mush_dir], 0
    jl um_probe
    add bx, 15

um_probe:
    push bx
    mov ax, [mush_y]
    sub ax, 8
    push ax
    call TileAt
    cmp ax, 1
    jb um_move
    cmp ax, 10
    ja um_move
    neg word [mush_dir]
    jmp um_gravity

um_move:
    mov ax, [t_nx]
    mov [mush_x], ax

um_gravity:
    mov bx, [mush_x]
    add bx, 8
    push bx
    mov ax, [mush_y]
    push ax
    call TileAt
    cmp ax, 1
    jb um_fall
    cmp ax, 10
    ja um_fall

    mov ax, [mush_y]
    and ax, 0FFF0h
    mov [mush_y], ax
    jmp um_touch

um_fall:
    add word [mush_y], 2
    cmp word [mush_y], 208
    jl um_touch
    mov byte [mush_on], 0
    jmp um_end

um_touch:
    call CalcMarioBox

    mov ax, [mush_x]
    add ax, 2
    mov [o_l], ax
    add ax, 12
    mov [o_r], ax

    mov ax, [mush_y]
    sub ax, 14
    mov [o_t], ax
    mov ax, [mush_y]
    mov [o_b], ax

    call BoxHit
    cmp al, 1
    jne um_end

    call MakeSuper
    mov ax, 1000
    call AddScore
    mov byte [mush_on], 0
    jmp um_end

um_rising:
    dec word [mush_y]
    mov ax, [mush_y]
    cmp ax, [mush_top]
    jg um_end
    mov byte [mush_rise], 0

um_end:
    pop bx
    pop ax
    ret

; ==================================================
; MEMBER 3 : GAME RENDERING (map + objects + HUD)
; ==================================================

RenderGame:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    mov ax, [buffer_seg]
    mov es, ax

    mov al, 9
    call ClearBuffer

mov word [rect_x], 35
mov word [rect_y], 25
mov word [rect_w], 35
mov word [rect_h], 8
mov byte [rect_color], 15
call FillRect
mov word [rect_x], 220
mov word [rect_y], 45
mov word [rect_w], 45
mov word [rect_h], 8
mov byte [rect_color], 15
call FillRect

    call DrawMushroom
    call DrawMap
    call DrawUsedBlocks
    call DrawFlagPole
    call DrawCoins
    call DrawEnemies
    call DrawPop
    call Anim_DrawHero          ; [BONUS] was: call DrawHero

mov word [rect_x], 0
mov word [rect_y], 192
mov word [rect_w], 320
mov word [rect_h], 8
mov byte [rect_color], 6
call FillRect

    call DrawHUD

    cmp byte [game_state], ST_PAUSE
    jne rg_show

mov word [rect_x], 80
mov word [rect_y], 70
mov word [rect_w], 160
mov word [rect_h], 50
mov byte [rect_color], 15
call FillRect
mov word [rect_x], 82
mov word [rect_y], 72
mov word [rect_w], 156
mov word [rect_h], 46
mov byte [rect_color], 0
call FillRect
    mov word [text_scale], 2
mov word [text_y], 80
mov byte [text_color], 14
mov si, str_paused
call DrawStringC
    mov word [text_scale], 1
mov word [text_y], 102
mov byte [text_color], 15
mov si, str_paused2
call DrawStringC

rg_show:
    call CopyBuffer

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

DrawMushroom:
    cmp byte [mush_on], 0
    je dmu_end

    mov ax, [mush_x]
    sub ax, [camera_x]
    mov [sprite_x], ax
    mov ax, [mush_y]
    sub ax, 16
    mov [sprite_y], ax
    mov byte [spr_flip], 0
    mov si, spr_mushroom
    call DrawSpriteP
dmu_end:
    ret

DrawUsedBlocks:
    xor bx, bx

dub_loop:
    cmp bx, [used_count]
    jge dub_end

    mov si, bx
    shl si, 1
    mov ax, [used_list + si]
    xor dx, dx
    push bx
    mov bx, MAP_WIDTH
    div bx
    pop bx

    mov cl, 4
    shl ax, cl
    mov [rect_y], ax
    mov ax, dx
    shl ax, cl
    sub ax, [camera_x]

    cmp ax, 0
    jl dub_next
    cmp ax, 304
    jg dub_next

    mov [rect_x], ax
    mov word [rect_w], 16
    mov word [rect_h], 16
    mov byte [rect_color], 0
    call FillRect

    inc word [rect_x]
    inc word [rect_y]
    mov word [rect_w], 14
    mov word [rect_h], 14
    mov byte [rect_color], 6
    call FillRect

dub_next:
    inc bx
    jmp dub_loop

dub_end:
    ret

DrawFlagPole:
    mov ax, POLE_X
    sub ax, [camera_x]
    cmp ax, 16
jge percent_removed_4
jmp dfp_end
percent_removed_4:
    cmp ax, 314
jle percent_removed_5
jmp dfp_end
percent_removed_5:

    mov [rect_x], ax
    mov word [rect_y], POLE_TOP
    mov word [rect_w], 2
    mov word [rect_h], 144
    mov byte [rect_color], 10
    call FillRect

    mov ax, POLE_X
    sub ax, [camera_x]
    dec ax
    mov [rect_x], ax
    mov word [rect_y], POLE_TOP - 4
    mov word [rect_w], 4
    mov word [rect_h], 4
    mov byte [rect_color], 14
    call FillRect

    mov ax, POLE_X
    sub ax, [camera_x]
    sub ax, 14
    mov [rect_x], ax
    mov bx, [flag_y]
    mov [rect_y], bx
    mov word [rect_w], 14
    mov word [rect_h], 3
    mov byte [rect_color], 12
    call FillRect

    add word [rect_x], 2
    add word [rect_y], 3
    mov word [rect_w], 12
    call FillRect

    add word [rect_x], 2
    add word [rect_y], 3
    mov word [rect_w], 10
    call FillRect

dfp_end:
    ret

DrawCoins:
    xor bx, bx

dco_loop:
    cmp byte [coin_got + bx], 0
    jne dco_next

    mov di, bx
    shl di, 1
    mov ax, [coin_x + di]
    sub ax, [camera_x]
    cmp ax, -16
    jle dco_next
    cmp ax, 320
    jge dco_next
    mov [sprite_x], ax

    mov ax, [coin_y + di]
    mov [sprite_y], ax

    mov byte [spr_flip], 0
    mov si, spr_coin_a
    test byte [tick_count], 8
    jz dco_draw
    mov si, spr_coin_b

dco_draw:
    call DrawSpriteP

dco_next:
    inc bx
    cmp bx, COIN_MAX
    jl dco_loop
    ret

DrawEnemies:
    xor bx, bx

den_loop:
    mov dl, [en_state + bx]
    cmp dl, EN_WALK
    jb den_next

    mov di, bx
    shl di, 1
    mov ax, [en_x + di]
    sub ax, [camera_x]
    cmp ax, -16
    jle den_next
    cmp ax, 320
    jge den_next
    mov [sprite_x], ax
    mov word [sprite_y], EN_FEET - 16
    mov byte [spr_flip], 0

    cmp dl, EN_SQUISH
    jne den_not_flat
    mov si, spr_goomba_flat
    jmp den_draw

den_not_flat:
    cmp dl, EN_WALK
    jne den_shell

    cmp byte [en_type + bx], 0
    jne den_koopa

    mov si, spr_goomba
    test byte [tick_count], 8
    jz den_draw
    mov byte [spr_flip], 1
    jmp den_draw

den_koopa:
    mov si, spr_koopa
    cmp byte [en_dir + bx], 0
    jl den_draw
    mov byte [spr_flip], 1
    jmp den_draw

den_shell:
    mov si, spr_shell

den_draw:
    call DrawSpriteP

den_next:
    inc bx
    cmp bx, EN_MAX
jge percent_removed_6
jmp den_loop
percent_removed_6:
    ret

DrawPop:
    cmp byte [pop_on], 0
    je dpo_end

    mov ax, [pop_x]
    sub ax, [camera_x]
    mov [sprite_x], ax
    mov ax, [pop_y]
    mov [sprite_y], ax
    mov byte [spr_flip], 0
    mov si, spr_coin_a
    test byte [pop_t], 2
    jz dpo_draw
    mov si, spr_coin_b
dpo_draw:
    call DrawSpriteP
dpo_end:
    ret

DrawHero:
    mov ax, [hero_x]
    sub ax, [camera_x]
    mov [sprite_x], ax

    cmp byte [game_state], ST_DYING
    jne dhe_alive

    mov ax, [death_y]
    mov [sprite_y], ax
    jmp dhe_small

dhe_alive:
    cmp word [invuln_timer], 0
    je dhe_show
    test byte [invuln_timer], 2
    jnz dhe_end

dhe_show:
    mov ax, [hero_y]
    mov al, ah
    xor ah, ah

    cmp byte [form], 1
    je dhe_big

    sub ax, 16
    mov [sprite_y], ax

dhe_small:
    cmp byte [facing], 1
    jne dhe_flip
    call DrawSprite
    jmp dhe_end

dhe_flip:
    mov byte [spr_flip], 1
    mov si, mario_sprite
    call DrawSpriteP
    mov byte [spr_flip], 0
    jmp dhe_end

dhe_big:
    sub ax, 32
    mov [sprite_y], ax

    mov byte [spr_flip], 0
    cmp byte [facing], 1
    je dhe_big_draw
    mov byte [spr_flip], 1

dhe_big_draw:
    mov si, spr_big_top
    call DrawSpriteP
    add word [sprite_y], 16
    mov si, spr_big_bottom
    call DrawSpriteP
    mov byte [spr_flip], 0

dhe_end:
    ret

DrawHUD:
    mov word [text_scale], 1

mov word [text_x], 8
mov word [text_y], 3
mov byte [text_color], 15
mov si, str_score
call DrawString
    mov word [text_x], 56
    mov byte [text_color], 14
    call DrawScoreAt

mov word [text_x], 112
mov word [text_y], 3
mov byte [text_color], 15
mov si, str_coins
call DrawString
    mov al, [coins]
    xor ah, ah
    mov cx, 2
    mov word [text_x], 156
    mov byte [text_color], 14
    call DrawNumber

mov word [text_x], 184
mov word [text_y], 3
mov byte [text_color], 15
mov si, str_lives
call DrawString
    mov al, [lives]
    xor ah, ah
    mov cx, 2
    mov word [text_x], 228
    mov byte [text_color], 14
    call DrawNumber

mov word [text_x], 256
mov word [text_y], 3
mov byte [text_color], 15
mov si, str_time
call DrawString
    mov ax, [time_left]
    mov cx, 3
    mov word [text_x], 292
    mov byte [text_color], 14
    call DrawNumber

mov word [text_x], 8
mov word [text_y], 13
mov byte [text_color], 15
mov si, str_health
call DrawString
    mov word [text_x], 60
    mov byte [text_color], 12
    mov cl, [hp]
    xor ch, ch

dhu_heart:
    mov al, 3
    call DrawChar
    add word [text_x], 10
    loop dhu_heart

mov word [text_x], 112
mov word [text_y], 13
mov byte [text_color], 15
mov si, str_world
call DrawString

    mov si, str_small
    cmp byte [form], 1
    jne dhu_form
    mov si, str_super
dhu_form:
    mov word [text_x], 184
    mov byte [text_color], 10
    call DrawString
    ret

; ##################################################################
; ##  [BONUS] NEW CODE - everything from here to "END OF BONUS     ##
; ##  MODULES" is new. Nothing in this block replaces old code.    ##
; ##################################################################

; ==================================================
; [BONUS] MODULE A : SOUND EFFECTS (PC speaker)
; --------------------------------------------------
; PIT channel 2 makes the tone, port 61h bits 0-1 switch
; the speaker. (Channel 0, used by the game timer, is not
; touched.) A sound is a list of steps:
;     dw divisor        ; 1193182 / frequency in Hz
;     db ticks          ; length in game ticks (30 per sec)
; and ends with dw 0. divisor 1 = silent pause.
; Sfx_Update plays one tick per frame, so the game never
; stops to wait for a sound.
; ==================================================

SFX_REST        EQU 1

SFXP_NONE       EQU 0               ; priorities: a sound is only
SFXP_JUMP       EQU 1               ; replaced by one of equal or
SFXP_COIN       EQU 2               ; higher priority
SFXP_STOMP      EQU 3
SFXP_OVER       EQU 4

sfx_ptr         dw 0                ; next step to play
sfx_ticks       db 0                ; ticks left in current step
sfx_prio        db SFXP_NONE        ; 0 = nothing playing

sfx_data_jump:                      ; quick rising sweep
    dw 4560
    db 1
    dw 3619
    db 1
    dw 3044
    db 1
    dw 2415
    db 1
    dw 2032
    db 2
    dw 0

sfx_data_coin:                      ; B5 then E6
    dw 1208
    db 2
    dw 905
    db 6
    dw 0

sfx_data_stomp:                     ; falling thud
    dw 3044
    db 1
    dw 4831
    db 1
    dw 7670
    db 1
    dw 11931
    db 2
    dw 0

sfx_data_over:                      ; slow descending tune
    dw 2280
    db 8
    dw SFX_REST
    db 2
    dw 3044
    db 8
    dw SFX_REST
    db 2
    dw 3619
    db 8
    dw SFX_REST
    db 2
    dw 4063
    db 6
    dw 4560
    db 6
    dw 5424
    db 6
    dw 9121
    db 20
    dw 0

; ---- triggers: all registers are preserved ----------------------
Sfx_Jump:
    push ax
    push si
    mov si, sfx_data_jump
    mov al, SFXP_JUMP
    jmp short sfx_trigger

Sfx_Coin:
    push ax
    push si
    mov si, sfx_data_coin
    mov al, SFXP_COIN
    jmp short sfx_trigger

Sfx_Stomp:
    push ax
    push si
    mov si, sfx_data_stomp
    mov al, SFXP_STOMP
    jmp short sfx_trigger

Sfx_GameOver:
    push ax
    push si
    mov si, sfx_data_over
    mov al, SFXP_OVER

sfx_trigger:                        ; SI = sound, AL = priority
    cmp al, [sfx_prio]
    jb sfx_trigger_end              ; something more important plays
    mov [sfx_prio], al
    mov [sfx_ptr], si
    mov byte [sfx_ticks], 0
    call sfx_next_step              ; start immediately
sfx_trigger_end:
    pop si
    pop ax
    ret

; ---- called once per frame from main_game_loop -------------------
Sfx_Update:
    cmp byte [sfx_prio], SFXP_NONE
    je sfx_upd_end
    dec byte [sfx_ticks]
    jnz sfx_upd_end
    call sfx_next_step
sfx_upd_end:
    ret

sfx_next_step:
    push ax
    push si
    mov si, [sfx_ptr]
    mov ax, [si]                    ; divisor
    or ax, ax
    jz sfx_step_finish
    cmp ax, SFX_REST
    je sfx_step_rest

    push ax
    mov al, 0B6h                    ; channel 2, lo/hi, square wave
    out 43h, al
    pop ax
    out 42h, al
    mov al, ah
    out 42h, al
    in al, 61h
    or al, 03h                      ; speaker on
    out 61h, al
    jmp short sfx_step_store

sfx_step_rest:
    call sfx_speaker_off

sfx_step_store:
    mov al, [si + 2]
    mov [sfx_ticks], al
    add si, 3
    mov [sfx_ptr], si
    jmp short sfx_step_end

sfx_step_finish:
    call Sfx_Stop

sfx_step_end:
    pop si
    pop ax
    ret

Sfx_Stop:
    mov byte [sfx_prio], SFXP_NONE
    call sfx_speaker_off
    ret

sfx_speaker_off:
    push ax
    in al, 61h
    and al, 0FCh
    out 61h, al
    pop ax
    ret

; ==================================================
; [BONUS] MODULE B : WALKING ANIMATION
; --------------------------------------------------
; Uses the existing [pose] set by SetPose:
;   0 = standing -> your original Mario art
;   1 = walking  -> 4-step cycle  walk1, walk2, walk3, walk2
;   2 = in air   -> jump frame
; The cycle advances by DISTANCE moved, so the legs move
; faster when Mario runs with SHIFT.
; ==================================================

ANIM_STEP       EQU 0600h           ; new frame every 6 pixels (8.8)

anim_dist       dw 0                ; distance since last frame (8.8)
anim_index      dw 0                ; 0..3 position in the cycle

anim_small_tab  dw bn_walk1, bn_walk2, bn_walk3, bn_walk2
anim_big_tab    dw bn_big_leg1, bn_big_leg2, bn_big_leg3, bn_big_leg2

; ---- called from MoveMario after SetPose --------------------------
Anim_Update:
    push ax
    cmp byte [pose], 1
    jne anim_upd_reset

    mov ax, [hero_vx]
    or ax, ax
    jns anim_upd_abs
    neg ax
anim_upd_abs:
    add ax, [anim_dist]
    cmp ax, ANIM_STEP
    jb anim_upd_store
    sub ax, ANIM_STEP
    inc word [anim_index]
    and word [anim_index], 3
anim_upd_store:
    mov [anim_dist], ax
    jmp short anim_upd_end

anim_upd_reset:
    mov word [anim_dist], 0
    mov word [anim_index], 0
anim_upd_end:
    pop ax
    ret

; ---- called from RenderGame instead of DrawHero -------------------
; Standing and dying are still drawn by the original DrawHero.
Anim_DrawHero:
    cmp byte [game_state], ST_DYING
    je anim_use_original

    mov al, [pose]

    cmp byte [game_state], ST_FLAG  ; on the pole: jump frame until
    jne anim_have_pose              ; Mario reaches the ground
    mov al, 0
    cmp word [hero_y], START_FEET_Y*256
    jae anim_have_pose
    mov al, 2

anim_have_pose:
    cmp al, 0
    jne anim_moving

anim_use_original:
    jmp DrawHero                    ; DrawHero's RET returns for us

anim_moving:
    cmp word [invuln_timer], 0      ; same blinking rule as DrawHero
    je anim_visible
    test byte [invuln_timer], 2
    jnz anim_done

anim_visible:
    push ax
    mov ax, [hero_x]
    sub ax, [camera_x]
    mov [sprite_x], ax

    mov byte [spr_flip], 0
    cmp byte [facing], 1
    je anim_facing_ok
    mov byte [spr_flip], 1
anim_facing_ok:
    mov ax, [hero_y]
    mov al, ah
    xor ah, ah
    mov bx, ax                      ; BX = feet row in pixels
    pop ax                          ; AL = pose

    mov si, [anim_index]
    shl si, 1                       ; word table index

    cmp byte [form], 1
    je anim_big

    sub bx, 16
    mov [sprite_y], bx
    cmp al, 2
    je anim_small_jump
    mov si, [anim_small_tab + si]
    jmp short anim_small_draw
anim_small_jump:
    mov si, bn_jump
anim_small_draw:
    call DrawSpriteP
    jmp short anim_restore

anim_big:
    sub bx, 32
    mov [sprite_y], bx
    mov bx, [anim_big_tab + si]     ; BX = legs
    mov si, spr_big_top
    cmp al, 2
    jne anim_big_draw
    mov si, bn_big_jump_top
    mov bx, bn_big_legj
anim_big_draw:
    call DrawSpriteP
    add word [sprite_y], 16
    mov si, bx
    call DrawSpriteP

anim_restore:
    mov byte [spr_flip], 0
anim_done:
    ret

; ---- new animation frames (16 x 16, same colours as your art) -----
bn_walk1:
    db 0,0,0,4,4,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,0,0,0
    db 0,0,6,6,6,14,14,14,14,6,14,0,0,0,0,0
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,0,0,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,14,0,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,6,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 0,4,4,4,4,1,4,4,4,4,1,4,4,4,0,0
    db 14,14,4,4,4,1,1,1,1,1,1,4,4,4,14,14
    db 14,14,0,1,1,14,1,1,1,1,14,1,1,0,14,14
    db 0,0,0,1,1,1,1,1,1,1,1,1,1,6,6,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,6,6,0
    db 0,6,1,1,1,1,0,0,0,0,1,1,1,6,6,0
    db 6,6,6,6,0,0,0,0,0,0,0,1,1,6,6,0
    db 6,6,6,0,0,0,0,0,0,0,0,0,0,0,0,0

bn_walk2:
    db 0,0,0,4,4,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,0,0,0
    db 0,0,6,6,6,14,14,14,14,6,14,0,0,0,0,0
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,0,0,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,14,0,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,6,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 0,0,4,4,4,1,4,4,4,4,1,4,4,0,0,0
    db 0,0,4,4,4,1,1,1,1,1,1,4,4,0,0,0
    db 0,0,1,1,14,14,1,1,1,1,14,1,1,0,0,0
    db 0,0,0,1,14,14,1,1,1,1,1,1,1,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,0,0,0,1,1,1,1,1,1,0,0,0,0,0
    db 0,0,0,0,0,6,6,6,6,6,6,0,0,0,0,0
    db 0,0,0,0,0,6,6,6,6,6,6,6,0,0,0,0

bn_walk3:
    db 0,0,0,4,4,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,0,0,0
    db 0,0,6,6,6,14,14,14,14,6,14,0,0,0,0,0
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,0,0,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,14,0,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,6,0,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,0,0,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 0,4,4,4,4,1,4,4,4,4,1,4,4,4,0,0
    db 0,4,4,4,4,1,1,1,1,1,1,4,4,4,0,0
    db 0,14,14,1,1,14,1,1,1,1,14,1,14,14,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,1,0,0
    db 0,0,1,1,1,1,1,0,0,1,1,1,1,1,0,0
    db 0,0,6,6,6,6,0,0,0,0,6,6,6,6,0,0
    db 0,6,6,6,6,6,0,0,0,0,6,6,6,6,6,0

bn_jump:
    db 0,0,0,4,4,4,4,4,4,4,4,0,0,14,14,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,14,14,14
    db 0,0,6,6,6,14,14,14,14,6,14,0,0,14,14,14
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,4,4,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,4,4,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,6,4,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,14,4,4,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,4,0,0,0
    db 4,4,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 4,4,4,4,1,1,1,1,1,1,4,4,0,0,6,6
    db 14,14,1,1,14,1,1,1,1,14,1,1,1,1,6,6
    db 14,14,14,1,1,1,1,1,1,1,1,1,1,1,6,6
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,1,6,6
    db 0,6,6,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 6,6,6,1,1,1,1,0,0,0,0,0,0,0,0,0
    db 6,6,0,0,0,0,0,0,0,0,0,0,0,0,0,0

bn_big_jump_top:
    db 0,0,0,4,4,4,4,4,4,4,4,0,0,14,14,0
    db 0,0,4,4,4,4,4,4,4,4,4,4,0,14,14,14
    db 0,0,6,6,6,14,14,14,14,6,14,14,0,14,14,14
    db 0,6,6,6,14,14,14,14,14,6,14,14,14,4,4,0
    db 0,6,6,6,14,14,14,14,14,14,6,14,14,14,4,0
    db 0,0,6,6,14,14,14,14,14,6,6,6,4,4,0,0
    db 0,0,0,14,14,14,14,14,14,14,14,4,4,0,0,0
    db 0,0,4,4,1,4,4,4,4,1,4,4,4,0,0,0
    db 4,4,4,4,1,4,4,4,4,1,4,4,0,0,0,0
    db 4,4,4,4,1,1,1,1,1,1,4,4,0,0,0,0
    db 14,14,1,1,14,1,1,1,1,14,1,1,0,0,0,0
    db 14,14,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0

bn_big_leg1:
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 0,0,1,1,1,1,1,0,0,1,1,1,1,0,0,0
    db 0,1,1,1,1,1,0,0,0,1,1,1,1,1,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 1,1,1,1,0,0,0,0,0,0,0,1,1,1,1,0
    db 1,1,1,1,0,0,0,0,0,0,0,1,1,1,1,0
    db 1,1,1,1,0,0,0,0,0,0,0,0,1,1,1,1
    db 1,1,1,0,0,0,0,0,0,0,0,0,1,1,1,1
    db 1,1,1,0,0,0,0,0,0,0,0,0,0,1,1,1
    db 6,6,6,0,0,0,0,0,0,0,0,0,6,6,6,6
    db 6,6,6,6,0,0,0,0,0,0,0,0,6,6,6,6
    db 6,6,6,6,6,0,0,0,0,0,0,0,0,6,6,0

bn_big_leg2:
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,0,1,1,1,1,1,1,1,1,0,0,0,0,0
    db 0,0,0,1,1,1,1,1,1,1,1,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0
    db 0,0,0,0,6,6,6,6,6,6,0,0,0,0,0,0
    db 0,0,0,0,6,6,6,6,6,6,6,0,0,0,0,0
    db 0,0,0,0,6,6,6,6,6,6,6,0,0,0,0,0

bn_big_leg3:
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,0,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,1,1,1,1,1,0,0,0
    db 0,0,1,1,1,1,0,0,0,1,1,1,1,0,0,0
    db 0,1,1,1,1,0,0,0,0,1,1,1,1,0,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,1,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,6,6,6,6,0,0,0,0,0,6,6,6,6,0,0
    db 6,6,6,6,6,0,0,0,0,0,6,6,6,6,6,0
    db 6,6,6,6,6,0,0,0,0,0,6,6,6,6,6,0

bn_big_legj:
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 0,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0
    db 0,1,1,1,1,1,0,0,1,1,1,1,1,1,1,0
    db 1,1,1,1,1,0,0,0,0,0,1,1,1,1,1,6
    db 1,1,1,1,0,0,0,0,0,0,0,0,1,1,6,6
    db 1,1,1,1,0,0,0,0,0,0,0,0,0,6,6,6
    db 1,1,1,0,0,0,0,0,0,0,0,0,0,6,6,6
    db 1,1,1,0,0,0,0,0,0,0,0,0,0,0,6,6
    db 6,6,6,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 6,6,6,6,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,6,6,6,6,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,6,6,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; ==================================================
; [BONUS] MODULE C : SECOND LEVEL + PROGRESSION
; --------------------------------------------------
; Level 2 has the same size as level 1 (60 x 12), so the
; camera, flag pole and physics work unchanged. Its data is
; copied INTO your existing tables (coin_x, coin_y,
; init_en_type, init_en_x, qb_table). Level 1 values are
; saved first and copied back when level 1 is loaded.
; ==================================================

FIRST_LEVEL     EQU 1
LAST_LEVEL      EQU 2
NEXT_WAIT       EQU 150             ; auto-continue after 5 seconds

COIN_BYTES      EQU COIN_MAX*4      ; coin_x + coin_y
ENEMY_BYTES     EQU EN_MAX*3        ; init_en_type + init_en_x
QB_BYTES        EQU 17              ; 5 entries * 3 + end word

cur_level       db FIRST_LEVEL
l1_saved        db 0
next_timer      dw 0

l1_coins        times COIN_BYTES  db 0
l1_enemies      times ENEMY_BYTES db 0
l1_qb           times QB_BYTES    db 0

; ---- level 2 data (same order and size as the level 1 tables) ----
l2_coins:
    dw 88,104,224,240,328,432,448,464,480,752,768,848   ; x
    dw 100,100,118,118,96,62,62,62,62,96,96,130         ; y

l2_enemies:
    db 0,1,0,1,0,1                                      ; 0=Goomba 1=Koopa
    dw 192,280,400,464,608,848                          ; x

l2_qb:                              ; ? blocks that give a mushroom
    dw (8)*MAP_WIDTH+(6)
    db 1
    dw (5)*MAP_WIDTH+(28)
    db 1
    dw (8)*MAP_WIDTH+(24)
    db 0
    dw (8)*MAP_WIDTH+(41)
    db 0
    dw (8)*MAP_WIDTH+(42)
    db 0
    dw 0FFFFh

; ---- level 2 map: edit these rows to change the level ------------
;  . empty   # ground   B brick   ? question block
;  [ ] pipe top   { } pipe body   | flag pole (keep in column 56)
l2_map:
    db '............................................................'   ; row 0
    db '............................................................'   ; row 1
    db '........................................................|...'   ; row 2
    db '........................................................|...'   ; row 3
    db '........................................................|...'   ; row 4
    db '...........................B?BB.........................|...'   ; row 5
    db '........................................................|...'   ; row 6
    db '........................................................|...'   ; row 7
    db '.....B?B...............B?B..........[]...??...#..#......|...'   ; row 8
    db '....................[]..............{}.......##..##.....|...'   ; row 9
    db '....................{}..............{}......###..###....|...'   ; row 10
    db '##############..###############..##############..###########'   ; row 11

l2_symbols      db '.#B?[]{}|'
l2_codes        db TILE_EMPTY, TILE_GROUND, TILE_BRICK, TILE_QUESTION
                db TILE_PIPE_TL, TILE_PIPE_TR, TILE_PIPE_BL, TILE_PIPE_BR
                db TILE_FLAG_POLE
L2_SYMBOLS      EQU 9

str_lvl_next    db 'NEXT: WORLD 1-2',0
str_lvl_enter   db 'Press ENTER to continue',0

; ---- called from NewGame -----------------------------------------
Level_NewGame:
    mov byte [cur_level], FIRST_LEVEL
    call Sfx_Stop                   ; stop the game over tune on retry
    ret

; ---- called from StartLevel right after SetupLevel ----------------
; (before InitEnemies / InitCoins, which read the tables)
Level_Load:
    push ax
    push bx
    push cx
    push si
    push di
    push es

    push cs
    pop es
    cld

    cmp byte [l1_saved], 1
    je lvl_saved
    mov si, coin_x                  ; first call: back up level 1
    mov di, l1_coins
    mov cx, COIN_BYTES
    rep movsb
    mov si, init_en_type
    mov di, l1_enemies
    mov cx, ENEMY_BYTES
    rep movsb
    mov si, qb_table
    mov di, l1_qb
    mov cx, QB_BYTES
    rep movsb
    mov byte [l1_saved], 1

lvl_saved:
    mov word [next_timer], 0
    mov al, [cur_level]
    add al, '0'
    mov [str_world + 8], al         ; "WORLD 1-1" / "WORLD 1-2"

    cmp byte [cur_level], FIRST_LEVEL
    jne lvl_two

    mov si, l1_coins                ; level 1: map is already built,
    mov di, coin_x                  ; only restore the tables
    mov cx, COIN_BYTES
    rep movsb
    mov si, l1_enemies
    mov di, init_en_type
    mov cx, ENEMY_BYTES
    rep movsb
    mov si, l1_qb
    mov di, qb_table
    mov cx, QB_BYTES
    rep movsb
    jmp lvl_done

lvl_two:
    mov si, l2_coins
    mov di, coin_x
    mov cx, COIN_BYTES
    rep movsb
    mov si, l2_enemies
    mov di, init_en_type
    mov cx, ENEMY_BYTES
    rep movsb
    mov si, l2_qb
    mov di, qb_table
    mov cx, QB_BYTES
    rep movsb

    mov si, l2_map                  ; translate characters to tiles
    xor di, di                      ; DI = tile index 0..719
    mov cx, MAP_WIDTH*MAP_HEIGHT
lvl_tile:
    lodsb
    xor bx, bx
lvl_find:
    cmp al, [l2_symbols + bx]
    je lvl_found
    inc bx
    cmp bx, L2_SYMBOLS
    jb lvl_find
    xor bx, bx                      ; unknown character = empty
lvl_found:
    mov al, [l2_codes + bx]
    mov [original_map + di], al
    mov [working_map + di], al
    inc di
    loop lvl_tile

lvl_done:
    pop es
    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret

; ---- called from StateClear ---------------------------------------
; CF = 0 : let the original code draw the Course Clear screen
;          (time bonus still counting, or last level finished)
; CF = 1 : level 1 finished, this routine handled the frame
Level_ClearHook:
    cmp byte [cur_level], LAST_LEVEL
    jae lch_original
    cmp word [time_left], 0
    jne lch_original

    call Level_RenderNext
    inc word [next_timer]

    mov bl, SC_ENTER
    call EdgeKey
    cmp al, 1
    je lch_advance
    cmp word [next_timer], NEXT_WAIT
    jb lch_handled

lch_advance:                        ; score, coins and lives are kept
    inc byte [cur_level]
    mov al, [cur_level]
    add al, '0'
    mov [str_world + 8], al
    mov word [state_timer], 0
    mov byte [game_state], ST_LIFELOST  ; reuse the "GET READY" card,
                                        ; which then calls StartLevel
lch_handled:
    stc
    ret

lch_original:
    clc
    ret

Level_RenderNext:
    push ax
    push cx
    push si
    push es

    mov ax, [buffer_seg]
    mov es, ax
    xor al, al
    call ClearBuffer

    mov al, 2
    call DrawFrameBox

    mov word [text_scale], 2
    mov word [text_y], 40
    mov byte [text_color], 14
    mov si, str_clear
    call DrawStringShadow

    mov word [text_x], 56
    mov word [text_y], 86
    mov byte [text_color], 15
    mov si, str_final
    call DrawString
    mov word [text_x], 168
    call DrawScoreAt

    mov word [text_y], 120
    call DrawStatsLine

    mov word [text_scale], 1
    mov word [text_y], 148
    mov byte [text_color], 15
    mov si, str_lvl_next
    call DrawStringC
    mov word [text_y], 164
    mov byte [text_color], 10
    mov si, str_lvl_enter
    call DrawStringC

    call CopyBuffer

    pop es
    pop si
    pop cx
    pop ax
    ret

; ##################################################################
; ##                    END OF BONUS MODULES                      ##
; ##################################################################

; ==================================================
; STACK SPACE
; ==================================================

    TIMES 1024 DB 0

stack_top:
program_end: