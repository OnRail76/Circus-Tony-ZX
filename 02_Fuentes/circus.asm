; ============================================================
;  CIRCUS TONY  -  ZX Spectrum 48K
;  (c) 2026 Tony C. Ware
;  V0.5.1:  O/P (o Z/X), Q/A, ESPACIO latigo o salto segun acto, H pausa
;  Kempston: direcciones y fuego (latigo o salto segun acto)
; ============================================================
SAND        EQU 0x70
SPR_RAM     EQU 0xB000
ENTS        EQU 0xDC00
ENT_N       EQU 8
ENT_SZ      EQU 16
ITEM_X      EQU 112
ITEM_LANE   EQU 1

E_TYPE      EQU 0
E_X         EQU 1
E_LANE      EQU 2
E_ANIM      EQU 3
E_HP        EQU 4
E_HURT      EQU 5
E_SPDL      EQU 6
E_SPDH      EQU 7
E_XF        EQU 8
E_X1        EQU 9
E_X2        EQU 10
E_DX        EQU 11
E_DROW      EQU 12
E_DFID      EQU 13
E_DFL       EQU 14

T_IMP       EQU 1
T_BAT       EQU 2
T_LION      EQU 3
T_RING      EQU 4
T_BOSS      EQU 5
T_HEART     EQU 6
T_POTION    EQU 7
T_FIRE      EQU 8

        ORG 0x8000
start:  di
        ld sp,0xFF00
        im 1
        ei
        xor a
        out (0xFE),a
        call init_sprites
        ld hl,0
        ld (hiscore),hl
        ld a,r
        or 1
        ld (seed),a

; ------------------------------------------------------------
title:  xor a
        ld (demo),a
        ld (phase),a
        ld (idle_ticks),a
        ld (idle_ticks+1),a
        ld (death_timer),a
        ld (celebrate),a
        ld (runner),a
        ld (boss_on),a
        ld (crowd_react),a
        ld (start_phase),a
        ld (cheat),a
        ld (cheat_steps),a
        ld (menu_choice),a
        ld (bordr),a
        out (0xFE),a
        ld a,0xFF
        ld (kdet),a
        call draw_title
        call kdetect
        ld a,(kdet)
        ld (ctl),a
        ld a,1
        ld (sq_abort),a
        ld hl,music
        call play_seq
        xor a
        ld (sq_abort),a
        ; Music may have been interrupted by navigation: allow that input.
        call read_input
        ld a,(inp)
        and 4
        ld (menu_prev),a
        ; Suppress a held fire on return from a game/demo.
tt_w:   halt
        call kdetect
        ld a,(kdet)
        ld (ctl),a
        call title_idle
        ld a,0xF7
        in a,(0xFE)
        bit 4,a
        jp z,select_phase
        ld a,0xEF
        in a,(0xFE)
        bit 4,a
        jp z,toggle_cheat
        call wave_step
        call rnd
        or 1
        ld (seed),a
        call read_input
        ld a,(inp)
        and 31
        ld b,a
        ld a,(menu_prev)
        cpl
        and b
        ld c,a
        ld a,b
        ld (menu_prev),a
        ld a,c
        bit 3,a
        jr nz,menu_up
        bit 4,a
        jr nz,menu_down
        bit 0,a
        jr nz,menu_secret
        bit 1,a
        jr nz,menu_clear_secret
        bit 2,a
        jp z,tt_w
        ld a,(cheat_steps)
        cp 2
        jr z,tt_activate
        ld a,(menu_choice)
        or a
        jr z,tt_normal
        cp 1
        jr z,hard_start
        jr runner_start
menu_up:
        ld a,(menu_choice)
        or a
        jr nz,menu_dec
        ld a,3
menu_dec:
        dec a
        jr menu_change
menu_down:
        ld a,(menu_choice)
        inc a
        cp 3
        jr c,menu_change
        xor a
menu_change:
        ld (menu_choice),a
        xor a
        ld (cheat_steps),a
        call draw_menu
        jp tt_w
menu_secret:
        ld a,(cheat_steps)
        cp 2
        jp nc,tt_w
        inc a
        ld (cheat_steps),a
        jp tt_w
menu_clear_secret:
        xor a
        ld (cheat_steps),a
        jp tt_w
tt_activate:
        xor a
        ld (cheat_steps),a
        jp toggle_cheat
tt_normal:
        xor a
        ld (hard),a
        jr mode_start
hard_start:
        ld a,1
        ld (hard),a
        jr mode_start
runner_start:
        xor a
        ld (start_phase),a
        ld (hard),a
        ld a,1
        ld (runner),a
mode_start:
        call wait_release
        jp new_game

; ------------------------------------------------------------
new_game:
        ld a,40
        ld (px),a
        ld a,1
        ld (lane),a
        ld a,(start_phase)
        inc a
        ld (phase),a
        ld a,3
        ld (lives),a
        ld a,64
        ld (energy),a
        call update_need
        ld a,60
        ld (sp_t),a
        xor a
        ld (jt),a
        ld (wt),a
        ld (mvcd),a
        ld (pan),a
        ld (inv),a
        ld (tamed),a
        ld (boss_on),a
        ld (pending),a
        ld (fx_ptr),a
        ld (fx_ptr+1),a
        ld (boss_n),a
        ld (wh_len),a
        ld (frame),a
        ld (acro_on),a
        ld (acro_request),a
        ld (last_lane),a
        ld (last_type),a
        ld (combo),a
        ld (loop_n),a
        ld (event_n),a
        ld (crowd_react),a
        ld (death_timer),a
        ld (celebrate),a
        ld (spark_timer),a
        ld (spark_drawn),a
        ld hl,0
        ld (score),hl
        ld hl,200
        ld (nextlife),hl
        ld a,(0x5C78)
        ld (damage_clock),a
        call draw_scene
        call ents_clear
        ld a,0xFF
        ld (pl_dfid),a
        call draw_hud
        call player_redraw
        ld a,(demo)
        or a
        call nz,draw_demo_label
        ld a,(runner)
        or a
        jp nz,acro_enter
        ld a,(phase)
        call is_acro
        jp z,acro_enter

; ------------------------------------------------------------
mainloop:
        halt
        call spark_erase
        call read_input
        ld a,(demo)
        or a
        call nz,demo_input
        call damage_tick
        ld a,(death_timer)
        or a
        jp nz,death_frame
        ld a,(lives)
        or a
        jp z,game_over
        ld a,(inp)
        bit 6,a
        call nz,do_pause
        ld hl,frame
        inc (hl)
        ld a,(hl)
        and 1
        call z,energy_regen
        ld a,(acro_on)
        or a
        jp nz,acro_frame
        call player_update
        call ents_update
        ld a,(death_timer)
        or a
        jp nz,frame_end
        ld a,(acro_request)
        or a
        jp nz,acro_enter
        call boss_pending
        call spawner
frame_end:
        call spark_show
        call player_attr_fix
        call wave_step
        call sfx_tick
        ld a,(lives)
        or a
        jr nz,fe_alive
        ld a,(death_timer)
        or a
        jp nz,mainloop
        jp game_over
fe_alive: ld a,(death_timer)
        or a
        jp nz,mainloop
        ld a,(phase)
        cp 16
        jp nc,victory
        jp mainloop

; ------------------------------------------------------------
energy_regen:
        ld a,(acro_on)
        or a
        ret nz
        ld a,(energy)
        cp 64
        ret nc
        inc a
        ld (energy),a
        jp draw_bar

; ------------------------------------------------------------
do_pause:
        ld a,6
        out (0xFE),a
        call wait_release
        call wait_press
        call wait_release
        ld a,(0x5C78)
        ld (damage_clock),a
        ld a,(bordr)
        out (0xFE),a
        ret

; ------------------------------------------------------------
game_over:
        ld a,(demo)
        or a
        jp nz,title
        ld a,(cheat)
        or a
        jr nz,go_normal
        ld a,(runner)
        or a
        jr z,go_normal
        ld hl,(score)
        ld de,(runner_hi)
        or a
        sbc hl,de
        jr c,go_normal
        ld hl,(score)
        ld (runner_hi),hl
go_normal:
        ld a,0x72
        ld (ps_attr),a
        ld hl,s_over
        ld b,19
        ld c,9
        call print_str
        ld a,(runner)
        or a
        jr nz,go_snd
        ld a,(cheat)
        or a
        jr nz,go_snd
        ld a,(start_phase)
        or a
        jr nz,go_snd
        call rank_score
        ld hl,(score)
        ld de,(hiscore)
        or a
        sbc hl,de
        jr z,go_snd
        jr c,go_snd
        ld hl,(score)
        ld (hiscore),hl
        ld hl,s_newrec
        ld b,21
        ld c,9
        call print_str
go_snd: ld a,2
        ld (bordr),a
        out (0xFE),a
        ld hl,sfx_over
        call play_seq
        xor a
        ld (bordr),a
        out (0xFE),a
        ld b,150
go_w:   halt
        djnz go_w
        call wait_release
        call show_ranks
        call wait_press
        call wait_release
        jp title

; ------------------------------------------------------------
victory:
        ld a,(demo)
        or a
        jp nz,title
        call whip_xor
        xor a
        ld (wh_len),a
        ld (wt),a
        ld (jt),a
        ld (inv),a
        ld a,1
        ld (lane),a
        ld (celebrate),a
        ld a,112
        ld (px),a
        call ac_reset_scene
        ld a,100
        ld (crowd_react),a
        call player_redraw
        ld a,0x72
        ld (ps_attr),a
        ld hl,s_win1
        ld b,18
        ld c,5
        call print_str
        ld hl,s_win2
        ld b,20
        ld c,6
        call print_str
        ld a,(cheat)
        or a
        jr nz,vi_snd
        ld a,(start_phase)
        or a
        jr nz,vi_snd
        ld hl,(score)
        ld de,(hiscore)
        or a
        sbc hl,de
        jr z,vi_snd
        jr c,vi_snd
        ld hl,(score)
        ld (hiscore),hl
vi_snd: ld a,6
        ld (bordr),a
        out (0xFE),a
        ld hl,sfx_win
        call play_seq
        xor a
        ld (bordr),a
        out (0xFE),a
        ld b,100
vi_w:   halt
        push bc
        ld hl,frame
        inc (hl)
        call player_redraw
        call wave_step
        pop bc
        djnz vi_w
        xor a
        ld (celebrate),a
        call wait_release
        call wait_press
        call wait_release
        ld hl,loop_n
        ld a,(hl)
        cp 3
        jr nc,vi_loop
        inc (hl)
vi_loop: ld a,1
        ld (phase),a
        call update_need
        xor a
        ld (boss_on),a
        ld (pending),a
        ld (tamed),a
        ld (combo),a
        ld (wt),a
        ld (wh_len),a
        ld (jt),a
        ld (inv),a
        ld a,60
        ld (sp_t),a
        ld a,40
        ld (px),a
        ld a,1
        ld (lane),a
        call ac_reset_scene
        jp mainloop

; ------------------------------------------------------------
wait_press:
wp1:    xor a
        in a,(0xFE)
        and 0x1F
        cp 0x1F
        ret nz
        ld a,(ctl)
        or a
        jr z,wp1
        in a,(0x1F)
        bit 4,a
        jr z,wp1
        ret

wait_release:
wr1:    xor a
        in a,(0xFE)
        and 0x1F
        cp 0x1F
        jr nz,wr1
        ld a,(ctl)
        or a
        ret z
        in a,(0x1F)
        ld b,a
        and 0xE0
        ret nz
        bit 4,b
        jr nz,wr1
        ret

; ------------------------------------------------------------
; inp: bit0 izq, 1 der, 2 latigo, 3 arriba, 4 abajo, 5 salto, 6 pausa
read_input:
        ld c,0
        ld a,0xDF
        in a,(0xFE)
        bit 1,a
        jr nz,ri1
        set 0,c
ri1:    bit 0,a
        jr nz,ri2
        set 1,c
ri2:    ld a,0xFE
        in a,(0xFE)
        bit 1,a
        jr nz,ri3
        set 0,c
ri3:    bit 2,a
        jr nz,ri4
        set 1,c
ri4:    ld a,0x7F
        in a,(0xFE)
        bit 0,a
        jr nz,ri5
        set 2,c
ri5:    bit 2,a
        jr nz,ri6
        set 5,c
ri6:    ld a,0xFB
        in a,(0xFE)
        bit 0,a
        jr nz,ri7
        set 3,c
ri7:    ld a,0xFD
        in a,(0xFE)
        bit 0,a
        jr nz,ri8
        set 4,c
ri8:    ld a,0xBF
        in a,(0xFE)
        bit 4,a
        jr nz,ri9
        set 6,c
ri9:    ld a,(ctl)
        or a
        jr z,ri_end
        in a,(0x1F)
        ld b,a
        and 0xE0
        jr nz,ri_end
        ld a,b
        and 0x1F
        ld b,a
        bit 0,b
        jr z,rk1
        set 1,c
rk1:    bit 1,b
        jr z,rk2
        set 0,c
rk2:    bit 3,b
        jr z,rk3
        set 3,c
rk3:    bit 4,b
        jr z,rk5
        set 2,c
        jr rk5
rk5:    bit 2,b
        jr z,ri_end
        set 4,c
ri_end: ld a,c
        ld (inp),a
        ret

; ------------------------------------------------------------
; Jugador
player_update:
pu1:    ld a,(mvcd)
        or a
        jr z,pu2
        dec a
        ld (mvcd),a
pu2:    ld a,(wt)
        or a
        jr z,pu_attack
        ld a,(jt)
        or a
        jr z,pu_active
        dec a
        ld (jt),a
pu_active: jp pu_whip
pu_attack:
        ld a,(inp)
        bit 2,a
        jr z,pu_mv
        ld a,(energy)
        cp 16
        jr c,pu_mv
        sub 16
        ld (energy),a
        call draw_bar
        ld a,12
        ld (wt),a
        ld a,(px)
        add a,16
        ld b,a
        rrca
        rrca
        rrca
        and 31
        ld (wh_col),a
        ld a,b
        and 7
        ld b,a
        ld a,0xFF
        inc b
        dec b
        jr z,pu_m0
pu_ms:  srl a
        djnz pu_ms
pu_m0:  ld (wh_mask),a
        xor a
        ld (wh_len),a
        ld hl,sfx_whip
        call queue_fx
        jp pu_whip
pu_mv:  ld a,(inp)
        ld b,a
        ld a,(px)
        ld c,0
        bit 0,b
        jr z,pu_r
        cp 8
        jr c,pu_r
        sub 2
        ld c,1
pu_r:   bit 1,b
        jr z,pu_mm
        cp 200
        jr nc,pu_mm
        add a,2
        ld c,1
pu_mm:  ld (px),a
        ld a,c
        or a
        jr z,pu_stop
        ld a,(pan)
        inc a
        ld (pan),a
        jr pu_lane
pu_stop:ld (pan),a
pu_lane:ld a,(mvcd)
        or a
        jr nz,pu_jmp
        bit 3,b
        jr z,pu_dn
        ld a,(lane)
        or a
        jr z,pu_jmp
        dec a
        ld (lane),a
        ld a,8
        ld (mvcd),a
        jr pu_jmp
pu_dn:  bit 4,b
        jr z,pu_jmp
        ld a,(lane)
        cp 2
        jr nc,pu_jmp
        inc a
        ld (lane),a
        ld a,8
        ld (mvcd),a
pu_jmp: xor a
        ld (jt),a
pu_draw:jp player_redraw

pu_whip:
        ld a,(wt)
        ld b,a
        ld a,12
        sub b
        ld e,a
        ld d,0
        ld hl,whip_len
        add hl,de
        ld b,(hl)
        ld a,(wh_col)
        ld c,a
        ld a,32
        sub c
        cp b
        jr nc,pw_ok
        ld b,a
pw_ok:  push bc
        call whip_xor
        pop bc
        ld a,b
        ld (wh_len),a
        call whip_xor
        ld a,(wh_len)
        add a,a
        add a,a
        add a,a
        ld b,a
        ld a,(wh_col)
        add a,a
        add a,a
        add a,a
        add a,b
        jr nc,pw_t
        ld a,255
        jr pw_store
pw_t:   dec a
pw_store:
        ld (wh_tip2),a
        ld hl,wt
        dec (hl)
        jr nz,pw_end
        call whip_xor
        xor a
        ld (wh_len),a
pw_end: jp player_redraw

; dibuja/borra (XOR) el latigo: wh_len celdas desde wh_col, fila lane_row+1
whip_xor:
        ld a,(wh_len)
        or a
        ret z
        ld b,a
        ld a,(lane)
        ld e,a
        ld d,0
        ld hl,lane_row
        add hl,de
        ld a,(hl)
        inc a
        push bc
        ld b,a
        ld a,(wh_col)
        ld c,a
        call cell_addr
        pop bc
        inc d
        ld a,(wh_mask)
wx_l:   ld c,a
        ld a,(de)
        xor c
        ld (de),a
        inc d
        ld a,(de)
        xor c
        ld (de),a
        dec d
        inc e
        ld a,0xFF
        djnz wx_l
        ret

; dibuja al jugador si ha cambiado algo
player_redraw:
        ld a,(death_timer)
        or a
        jr z,prd_celebrate
        cp 6
        ld d,P_BURST0
        jr nc,prd_f
        ld d,P_BURST1
        jr prd_f
prd_celebrate:
        ld a,(celebrate)
        or a
        jr z,prd_normal
        ld a,(frame)
        and 8
        ld d,P_CHEER
        jr nz,prd_f
        ld d,P_STAND0
        jr prd_f
prd_normal:
        ld a,(wt)
        or a
        ld d,P_WHIP
        jr nz,prd_f
        ld a,(jt)
        or a
        ld d,P_JUMP
        jr nz,prd_f
        ld a,(pan)
        rrca
        rrca
        and 1
        add a,P_STAND0
        ld d,a
prd_f:  ld a,(lane)
        ld e,a
        push de
        ld d,0
        ld hl,lane_row
        add hl,de
        ld b,(hl)
        pop de
        ld a,(jt)
        or a
        jr z,prd_g
        dec b
        ld a,(acro_on)
        or a
        jr z,prd_g
        ld a,(jt)
        cp 7
        jr c,prd_g
        cp 23
        jr nc,prd_g
        dec b
prd_g:  ld a,(px)
        ld c,a
        ld e,0
        ld a,(death_timer)
        or a
        jr nz,prd_c
        ld a,(inv)
        or a
        jr z,prd_c
        and 4
        jr z,prd_c
        ld e,8
prd_c:  ld a,(pl_dfid)
        cp d
        jr nz,prd_do
        ld a,(pl_drow)
        cp b
        jr nz,prd_do
        ld a,(pl_dx)
        cp c
        jr nz,prd_do
        ld a,(pl_dfl)
        cp e
        ret z
prd_do: push bc
        push de
        ld a,(pl_dfid)
        cp 0xFF
        jr z,prd_nb
        ld a,SAND
        ld (sa_t),a
        ld (sa_b),a
        ld a,(pl_drow)
        ld b,a
        ld a,(pl_dx)
        ld c,a
        ld a,(pl_dfid)
        call spr_draw
prd_nb: pop de
        pop bc
        call player_colors
        ld (sa_t),a
        ld a,l
        ld (sa_b),a
        ld a,d
        ld (pl_dfid),a
        ld a,b
        ld (pl_drow),a
        ld a,c
        ld (pl_dx),a
        ld a,e
        ld (pl_dfl),a
        ld a,d
        jp spr_draw

; re-escribe los atributos del jugador (otro sprite pudo borrar celdas compartidas)
player_attr_fix:
        ld a,(pl_dfid)
        cp 0xFF
        ret z
        ld a,(pl_drow)
        ld b,a
        ld a,(pl_dx)
        rrca
        rrca
        rrca
        and 31
        ld c,a
        call attr_addr
        push hl
        ld a,(pl_dfl)
        ld e,a
        call player_colors
        ld e,a
        ld d,l
        pop hl
        ld a,32
        sub c
        cp 3
        jr c,paf_n
        ld a,3
paf_n:  ld c,a
        ld b,a
        push hl
paf_1:  ld (hl),e
        inc hl
        djnz paf_1
        pop hl
        ld a,32
        add a,l
        ld l,a
        jr nc,paf_2
        inc h
paf_2:  ld b,c
paf_3:  ld (hl),d
        inc hl
        djnz paf_3
        ret

; ------------------------------------------------------------
; Entidades
ents_clear:
        ld ix,ENTS
        ld de,ENT_SZ
        ld b,ENT_N
ec_l:   xor a
        ld (ix+E_TYPE),a
        ld (ix+E_DFID),0xFF
        add ix,de
        djnz ec_l
        ret

ents_update:
        ld ix,ENTS
        ld b,ENT_N
eu_l:   ld a,(lives)
        or a
        ret z
        push bc
        ld a,(ix+E_TYPE)
        or a
        push ix
        call nz,ent_run
        pop ix
        ld de,ENT_SZ
        add ix,de
        pop bc
        djnz eu_l
        ret

ent_run:
        ld a,(ix+E_HURT)
        or a
        jr z,er_nh
        dec a
        ld (ix+E_HURT),a
er_nh:  inc (ix+E_ANIM)
        ld a,(ix+E_TYPE)
        cp T_BOSS
        jp z,boss_run
        cp T_FIRE
        jp z,fire_run
        cp T_HEART
        jp nc,item_run
        ld a,(ix+E_XF)
        sub (ix+E_SPDL)
        ld (ix+E_XF),a
        ld a,(ix+E_X)
        sbc a,(ix+E_SPDH)
        ld (ix+E_X),a
        jr nc,er_ok
        ld a,(ix+E_TYPE)
        cp T_RING
        jp z,ent_remove
        call sub_score30
        jp ent_remove
er_ok:  ld a,(ix+E_TYPE)
        cp T_BAT
        call z,bat_lane
er_col: push ix
        call ent_whip_check
        pop ix
        ld a,(ix+E_TYPE)
        or a
        ret z
        cp T_HEART
        ret nc
        call ent_player_check
        ld a,(ix+E_TYPE)
        or a
        ret z
        jp ent_redraw

; cambio de carril del murcielago
bat_lane:
        dec (ix+E_X2)
        ret nz
        call rnd
        and 0x3F
        add a,50
        ld (ix+E_X2),a
        call rnd
        and 1
        ld a,(ix+E_LANE)
        jr z,bl_up
        cp 2
        jr z,bl_dn
        inc a
        ld (ix+E_LANE),a
        ret
bl_up:  or a
        jr z,bl_dn0
        dec a
        ld (ix+E_LANE),a
        ret
bl_dn0: inc a
        ld (ix+E_LANE),a
        ret
bl_dn:  dec a
        ld (ix+E_LANE),a
        ret

; ------------------------------------------------------------
ent_whip_check:
        ld a,(wh_len)
        or a
        ret z
        ld a,(wt)
        or a
        ret z
        ld a,(ix+E_TYPE)
        cp T_RING
        ret z
        cp T_HEART
        ret nc
        ld a,(ix+E_HURT)
        or a
        ret nz
        ld a,(lane)
        cp (ix+E_LANE)
        ret nz
        ld a,(wh_tip2)
        cp (ix+E_X)
        ret c
        ld a,(ix+E_X)
        ld b,a
        ld a,(px)
        cp b
        ret nc
        ld a,(ix+E_HP)
        dec a
        ld (ix+E_HP),a
        push af
        call spark_start
        pop af
        jp z,ent_kill
        ld (ix+E_HURT),24
        ld a,(ix+E_TYPE)
        cp T_BOSS
        call z,draw_bossbar
        ld hl,sfx_hurt
        jp queue_fx

; ------------------------------------------------------------
ent_player_check:
        ld a,(inv)
        or a
        ret nz
        ld a,(lane)
        cp (ix+E_LANE)
        ret nz
        ld c,(ix+E_TYPE)
        ld a,(ix+E_X)
        ld hl,px
        sub (hl)
        jr c,epc_left
        cp 12
        ret nc
        jr epc_w
epc_left:
        neg
        ld b,12
        ld d,a
        ld a,c
        cp T_BOSS
        jr nz,epc_lim
        ld b,28
epc_lim: ld a,d
        cp b
        ret nc
epc_w:  jp player_hit

player_hit:
        ld a,(cheat)
        or a
        ret nz
        xor a
        ld (combo),a
        ld a,80
        ld (crowd_react),a
        ld a,(lives)
        or a
        ret z
        ld a,(ix+E_TYPE)
        cp T_BOSS
        call nz,ent_remove
        ld a,(lives)
        dec a
        ld (lives),a
        call draw_lives
        call draw_combo
        call begin_damage
        ld a,2
        ld (bordr),a
        out (0xFE),a
        ld hl,sfx_hit
        call queue_fx
        xor a
        ld (bordr),a
        out (0xFE),a
        ret

; ------------------------------------------------------------
; muerte de una entidad por latigo
ent_kill:
        ld a,(ix+E_TYPE)
        ld (k_type),a
        ld a,(ix+E_X)
        ld (k_x),a
        ld a,(ix+E_LANE)
        ld (k_lane),a
        ld a,(k_type)
        dec a
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,type_tab+6
        add hl,de
        ld a,(hl)
        call combo_score
        call ent_remove
        ld a,(k_type)
        cp T_BOSS
        jp z,boss_dead
        ld hl,sfx_kill
        call queue_fx
        call item_drop
        jp progress

; ¿suelta un objeto? Siempre aparece en el mismo sitio, al alcance de Tony
; (centro de la arena, carril central) y solo si no hay ya otro objeto
item_drop:
        call rnd
        and 7
        ret nz
        call item_here
        or a
        ret nz
        ld b,ITEM_LANE
        ld c,ITEM_X
        call rnd
        and 0x10
        ld a,T_POTION
        jp z,spawn_ent
        ld a,(lives)
        cp 5
        ld a,T_POTION
        jp nc,spawn_ent
        ld a,T_HEART
        jp spawn_ent

; A=1 si ya hay un objeto en pantalla
item_here:
        push ix
        ld ix,ENTS
        ld de,ENT_SZ
        ld b,ENT_N
ih_l:   ld a,(ix+E_TYPE)
        cp T_HEART
        jr z,ih_y
        cp T_POTION
        jr z,ih_y
        add ix,de
        djnz ih_l
        pop ix
        xor a
        ret
ih_y:   pop ix
        ld a,1
        ret

; progreso de fase tras domar algo
progress:
        ld a,(acro_request)
        or a
        ret nz
        ld a,(boss_on)
        or a
        ret nz
        ld a,(tamed)
        inc a
        ld (tamed),a
        ld b,a
        ld a,(need)
        cp b
        ret nz
        xor a
        ld (tamed),a
        ld a,(phase)
        cp 5
        jr z,pr_boss
        cp 10
        jr z,pr_boss
        cp 15
        jr z,pr_boss
        inc a
        ld (phase),a
        call update_need
        ld a,(phase)
        call is_acro
        jr z,pr_acro
        call draw_phase
        call draw_act
        ld a,6
        ld (bordr),a
        out (0xFE),a
        ld hl,sfx_phase
        call queue_fx
        xor a
        ld (bordr),a
        out (0xFE),a
        ret
pr_acro:
        ld a,1
        ld (acro_request),a
        ret
pr_boss:
        ld (boss_n),a
        ld b,0
pb_d:   ld a,(boss_n)
        sub 5
        ld (boss_n),a
        inc b
        or a
        jr nz,pb_d
        ld a,b
        ld (boss_n),a
        add a,a
        add a,a
        add a,4
        ld (boss_max),a
        ld a,1
        ld (boss_on),a
        ld (pending),a
        ret
boss_pending:
        ld a,(pending)
        or a
        ret z
        call rnd
        and 3
        cp 3
        jr nz,pb_l
        ld a,1
pb_l:   ld b,a
        ld a,b
        ld (boss_ln),a
        ld a,T_BOSS
        ld c,214
        call spawn_ent
        ret c
        xor a
        ld (pending),a
        ld a,60
        ld (sp_t),a
        ld a,(boss_max)
        ld (ix+E_HP),a
        ld a,2
        ld (bordr),a
        out (0xFE),a
        ld hl,sfx_boss
        call queue_fx
        xor a
        ld (bordr),a
        out (0xFE),a
        call draw_bossbar
        jp draw_act

boss_dead:
        xor a
        ld (boss_on),a
        ld a,100
        ld (crowd_react),a
        ld a,(phase)
        inc a
        ld (phase),a
        call update_need
        call draw_phase
        call draw_bossbar
        call draw_act
        ld hl,sfx_phase
        call queue_fx
        call clear_items
        ld b,ITEM_LANE
        ld c,ITEM_X
        ld a,T_HEART
        jp spawn_ent

clear_items:
        ld ix,ENTS
        ld b,ENT_N
ci_loop: push bc
        ld a,(ix+E_TYPE)
        cp T_HEART
        call nc,ent_remove
        ld de,ENT_SZ
        add ix,de
        pop bc
        djnz ci_loop
        ret

; ------------------------------------------------------------
item_run:
        dec (ix+E_X1)
        jp z,ent_remove
        ld a,(jt)
        or a
        jr nz,ir_d
        ld a,(lane)
        cp (ix+E_LANE)
        jr nz,ir_d
        ld a,(ix+E_X)
        ld hl,px
        sub (hl)
        add a,11
        cp 23
        jr nc,ir_d
        ld a,(ix+E_TYPE)
        cp T_HEART
        jr nz,ir_p
        ld a,(lives)
        cp 5
        jr nc,ir_h
        inc a
        ld (lives),a
        call draw_lives
ir_h:   ld a,2
        call add_score10
        ld hl,sfx_life
        call queue_fx
        jp ent_remove
ir_p:   ld a,64
        ld (energy),a
        call draw_bar
        ld a,1
        call add_score10
        ld hl,sfx_item
        call queue_fx
        jp ent_remove
ir_d:   jp ent_redraw

; ------------------------------------------------------------
boss_run:
        ld a,(ix+E_LANE)
        ld (boss_ln),a
        dec (ix+E_X1)
        jr nz,br_1
        ld a,(boss_n)
        ld b,a
        ld a,80
        sub b
        sub b
        sub b
        sub b
        sub b
        sub b
        sub b
        sub b
        sub b
        sub b
        ld b,a
        call rnd
        and 15
        add a,b
        ld b,a
        ld a,(boss_n)
        cp 3
        jr nz,br_cadence
        ld a,(ix+E_HP)
        cp 9
        jr nc,br_cadence
        ld a,b
        sub 12
        ld b,a
br_cadence:
        ld (ix+E_X1),b
        ld a,(ix+E_X)
        sub 16
        ld c,a
        ld b,(ix+E_LANE)
        call rnd
        and 3
        ld a,T_FIRE
        jr nz,br_spawn
        ld a,(boss_n)
        cp 2
        ld a,T_IMP
        jr c,br_spawn
        jr z,br_bat
        call rnd
        and 1
        ld a,T_LION
        jr z,br_spawn
br_bat: ld a,T_BAT
br_spawn:
        push ix
        call spawn_ent
        pop ix
        ld hl,sfx_shot
        call queue_fx
br_1:   dec (ix+E_X2)
        jr nz,br_2
        call rnd
        and 0x3F
        ld b,a
        ld a,(boss_n)
        cp 1
        ld a,100
        jr z,br_delay
        ld a,(boss_n)
        cp 2
        ld a,70
        jr z,br_delay
        ld a,45
br_delay: add a,b
        ld (ix+E_X2),a
        call rnd
        and 3
        cp 3
        jr nz,br_3
        ld a,1
br_3:   ld (ix+E_LANE),a
br_2:   push ix
        call ent_whip_check
        pop ix
        ld a,(ix+E_TYPE)
        cp T_BOSS
        ret nz
        call ent_player_check
        ld a,(ix+E_TYPE)
        or a
        ret z
        jp ent_redraw

; ------------------------------------------------------------
; quita la entidad IX (borra su dibujo)
ent_remove:
        ld a,(ix+E_DFID)
        cp 0xFF
        jr z,erm_f
        ld b,a
        ld a,SAND
        ld (sa_t),a
        ld (sa_b),a
        ld a,(ix+E_DROW)
        ld c,(ix+E_DX)
        ld d,a
        ld a,b
        ld b,d
        call blit_ent
erm_f:  xor a
        ld (ix+E_TYPE),a
        ld (ix+E_DFID),0xFF
        ret

; B=fila C=x A=fid ; si es el jefe dibuja tambien la mitad derecha
blit_ent:
        push af
        push bc
        call spr_draw
        pop bc
        pop af
        ld d,a
        ld a,(ix+E_TYPE)
        cp T_BOSS
        ret nz
        ld a,c
        add a,16
        ld c,a
        ld a,d
        inc a
        jp spr_draw

; redibuja la entidad IX si cambio
ent_redraw:
        ld a,(ix+E_TYPE)
        dec a
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,type_tab
        add hl,de
        ld a,(hl)
        ld (er_at),a
        inc hl
        ld a,(hl)
        ld (er_ab),a
        inc hl
        ld a,(ix+E_ANIM)
        rrca
        rrca
        rrca
        and 1
        ld a,(hl)
        inc hl
        jr z,erd_f
        ld a,(hl)
erd_f:  ld d,a
        inc hl
        ld a,(hl)
        ld b,a
        ld a,(ix+E_LANE)
        ld e,a
        push de
        ld d,0
        ld hl,lane_row
        add hl,de
        ld a,(hl)
        add a,b
        ld b,a
        pop de
        ld c,(ix+E_X)
        ; destello
        ld e,0
        ld a,(ix+E_HURT)
        or a
        jr nz,erd_fl
        ld a,(ix+E_TYPE)
        cp T_BAT
        jr z,erd_x2
        cp T_BOSS
        jr z,erd_x2
        cp T_FIRE
        jr z,erd_cmp
        cp T_HEART
        jr c,erd_cmp
        ld a,(ix+E_X1)
        cp 60
        jr nc,erd_cmp
        jr erd_fl
erd_x2: ld a,(ix+E_TYPE)
        cp T_BOSS
        jr nz,erd_lane_flash
        ld a,(ix+E_X1)
        cp 12
        jr c,erd_fl
erd_lane_flash: ld a,(ix+E_X2)
        cp 20
        jr nc,erd_cmp
erd_fl: ld e,0x80
erd_cmp:ld a,(ix+E_TYPE)
        cp T_BOSS
        jr c,erd_q
        ld a,(ix+E_ANIM)
        and 0x0F
        jr z,erd_do
erd_q:  ld a,(ix+E_DFID)
        cp d
        jr nz,erd_do
        ld a,(ix+E_DROW)
        cp b
        jr nz,erd_do
        ld a,(ix+E_DX)
        cp c
        jr nz,erd_do
        ld a,(ix+E_DFL)
        cp e
        ret z
erd_do: push bc
        push de
        ld a,(ix+E_DFID)
        cp 0xFF
        jr z,erd_nb
        ld a,SAND
        ld (sa_t),a
        ld (sa_b),a
        ld b,(ix+E_DROW)
        ld c,(ix+E_DX)
        ld a,(ix+E_DFID)
        call blit_ent
erd_nb: pop de
        pop bc
        ld a,(er_at)
        or e
        ld (sa_t),a
        ld a,(er_ab)
        or e
        ld (sa_b),a
        ld (ix+E_DFID),d
        ld (ix+E_DROW),b
        ld (ix+E_DX),c
        ld (ix+E_DFL),e
        ld a,d
        jp blit_ent

; ------------------------------------------------------------
; A=tipo B=carril C=x ; devuelve IX en la nueva entidad (CF=1 si no hay hueco)
spawn_ent:
        cp T_IMP
        jr c,se_bad
        cp T_FIRE+1
        jr nc,se_bad
        cp T_FIRE
        jr z,se_lane
        cp T_HEART
        jr c,se_lane
        push af
        call item_here
        or a
        jr z,se_itemok
        pop af
        scf
        ret
se_itemok: pop af
        ld b,ITEM_LANE
        ld c,ITEM_X
se_lane:
        push af
        ld a,b
        cp 3
        jr c,se_valid
        pop af
se_bad: scf
        ret
se_valid:
        pop af
        push af
        ld ix,ENTS
        ld de,ENT_SZ
        ld h,ENT_N
se_f:   ld a,(ix+E_TYPE)
        or a
        jr z,se_ok
        add ix,de
        dec h
        jr nz,se_f
        pop af
        scf
        ret
se_ok:  pop af
        ld (ix+E_TYPE),a
        ld (ix+E_LANE),b
        ld (ix+E_X),c
        xor a
        ld (ix+E_XF),a
        ld (ix+E_HURT),a
        ld (ix+E_X1),a
        ld (ix+E_DFL),a
        ld (ix+E_SPDL),a
        ld (ix+E_SPDH),a
        ld (ix+E_DFID),0xFF
        ld a,(ix+E_TYPE)
        dec a
        ld e,a
        add a,a
        add a,a
        add a,a
        ld c,a
        ld b,0
        ld hl,type_tab+5
        add hl,bc
        ld a,(hl)
        ld (ix+E_HP),a
        ; velocidad
        ld a,e
        add a,a
        add a,a
        ld c,a
        ld hl,spd_tab
        add hl,bc
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push de
        ld e,(hl)
        inc hl
        ld d,(hl)
        pop hl
        ld a,(phase)
        ld b,a
        or a
        jr z,se_sp
se_pl:  add hl,de
        djnz se_pl
se_sp:  ld (ix+E_SPDL),l
        ld (ix+E_SPDH),h
        call rnd
        ld (ix+E_ANIM),a
        and 0x3F
        add a,50
        ld (ix+E_X2),a
        ld a,(ix+E_TYPE)
        cp T_BOSS
        jr nz,se_i
        ld a,70
        ld (ix+E_X1),a
        ld a,110
        ld (ix+E_X2),a
        jr se_e
se_i:   cp T_FIRE
        jr z,se_e
        cp T_HEART
        jr c,se_e
        ld (ix+E_X1),250
se_e:   or a
        ret

; ------------------------------------------------------------
spawner:
        ld a,(pending)
        or a
        ret nz
        ld hl,sp_t
        dec (hl)
        ret nz
        ld (hl),8
        ; count danger and occupied entry lanes
        ld ix,ENTS
        ld b,ENT_N
        xor a
        ld (dir_cost),a
        ld (dir_mask),a
        ld (dir_count),a
sp_scan:
        ld a,(ix+E_TYPE)
        or a
        jr z,sp_next
        cp T_HEART
        jr nc,sp_next
        ld hl,dir_count
        inc (hl)
        cp T_BOSS
        jr z,sp_next
        ld e,a
        ld d,0
        ld hl,dir_weights-1
        add hl,de
        ld a,(dir_cost)
        add a,(hl)
        ld (dir_cost),a
        ld a,(ix+E_X)
        cp 176
        jr c,sp_next
        ld e,(ix+E_LANE)
        ld d,0
        ld hl,dir_bits
        add hl,de
        ld a,(dir_mask)
        or (hl)
        ld (dir_mask),a
sp_next:
        ld de,ENT_SZ
        add ix,de
        djnz sp_scan
        ld a,(dir_count)
        cp 5
        ret nc
        ld a,(boss_on)
        or a
        jr z,sp_pick
        ld a,(dir_count)
        cp 3
        ret nc
sp_pick:
        call rnd
        and 3
        cp 3
        ret z
        ld (dir_lane),a
        ld e,a
        ld d,0
        ld hl,dir_bits
        add hl,de
        ld a,(dir_mask)
        and (hl)
        ret nz
        ld a,(last_lane)
        cp e
        jr nz,sp_type
        call rnd
        and 3
        ret nz
sp_type:
        call rnd
        and 3
        ld b,a
        ld a,(phase)
        cp 6
        ld a,T_IMP
        jr c,sp_early
        ld a,b
        cp 2
        ld a,T_IMP
        jr c,sp_budget
        ld a,T_BAT
        jr z,sp_budget
        ld a,T_LION
        jr sp_budget
sp_early:
        ld a,(phase)
        cp 3
        ld a,T_IMP
        jr c,sp_budget
        bit 1,b
        jr z,sp_budget
        ld a,T_BAT
sp_budget:
        ld b,a
        ld a,(event_n)
        or a
        jr z,sp_event_roll
        dec a
        ld (event_n),a
        ld a,(event_type)
        jr sp_event_done
sp_event_roll:
        call rnd
        and 31
        ld a,b
        jr nz,sp_event_done
        ld (event_type),a
        ld a,3
        ld (event_n),a
        ld a,b
sp_event_done:
        ld (dir_type),a
        ld b,a
        ld a,(phase)
        cp 3
        jr c,sp_weight
        ld a,(last_type)
        cp b
        jr nz,sp_weight
        call rnd
        and 1
        ret z
sp_weight:
        ld a,(dir_type)
        ld e,a
        ld d,0
        ld hl,dir_weights-1
        add hl,de
        ld a,(dir_cost)
        add a,(hl)
        ld b,a
        ld a,(phase)
        srl a
        add a,3
        ld c,a
        ld a,(hard)
        add a,c
        ld c,a
        ld a,(loop_n)
        add a,c
        cp b
        ret c
        ld a,(dir_lane)
        ld b,a
        ld c,240
        ld a,(dir_type)
        call spawn_ent
        ret c
        ld a,(dir_lane)
        ld (last_lane),a
        ld a,(dir_type)
        ld (last_type),a
        ld a,(phase)
        add a,a
        ld b,a
        ld a,62
        sub b
        ld b,a
        ld a,(hard)
        add a,a
        add a,a
        add a,a
        ld c,a
        ld a,(loop_n)
        add a,a
        add a,c
        ld c,a
        ld a,b
        sub c
        ld b,a
        call rnd
        and 31
        add a,b
        ld (sp_t),a
        ; occasional breather
        call rnd
        and 7
        ret nz
        ld a,(sp_t)
        add a,45
        ld (sp_t),a
        ret

; Standalone acrobatics: one moving 16x32 hoop at a time.
acro_enter:
        xor a
        ld (combo),a
        ld (acro_request),a
        ld (wt),a
        ld (wh_len),a
        ld (jt),a
        ld (pan),a
        ld (ring_active),a
        ld (ring_done),a
        ld (ring_chain),a
        ld (jump_latch),a
        ld a,2
        ld (runner_speed),a
        ld a,1
        ld (acro_on),a
        ld a,2
        ld (lane),a
        ld a,40
        ld (px),a
        ld a,(runner)
        or a
        ld a,10
        jr nz,ac_count
        ld a,(phase)
        srl a
        add a,8
ac_count:
        ld (ring_left),a
        ld a,65
        ld (ring_wait),a
        call ac_reset_scene
        ld b,20
        ld c,0
ac_floor:
        ld hl,tile_acfloor
        ld a,SAND
        call draw_cell
        inc c
        ld a,c
        cp 32
        jr nz,ac_floor
        ld a,0x72
        ld (ps_attr),a
        ld hl,s_acro
        ld b,12
        ld c,7
        call print_str
        call ac_hud
        jp frame_end
ac_reset_scene:
        xor a
        ld (spark_timer),a
        ld (spark_drawn),a
        call draw_scene
        call ents_clear
        ld a,0xFF
        ld (pl_dfid),a
        call draw_hud
        jp player_redraw
acro_frame:
ac_jump:
        ld a,(inp)
        and 4
        jr nz,ac_pressed
        ld (jump_latch),a
        jr ac_tick
ac_pressed:
        ld a,(jump_latch)
        or a
        jr nz,ac_tick
        ld a,1
        ld (jump_latch),a
        ld a,(jt)
        or a
        jr nz,ac_tick
        ld a,29
        ld (jt),a
        ld hl,sfx_jump
        call queue_fx
ac_tick:
        ld a,(jt)
        or a
        jr z,ac_walk
        dec a
        ld (jt),a
ac_walk:
        call ac_floor_step
        ld hl,pan
        inc (hl)
        call player_redraw
        ld a,(ring_active)
        or a
        jr nz,ac_move
        ld hl,ring_wait
        dec (hl)
        jp nz,ac_end
        ld a,232
        ld (ring_x),a
        ld a,1
        ld (ring_active),a
        xor a
        ld (ring_done),a
        ld a,(runner)
        or a
        jr z,ac_campaign_speed
        ld a,(runner_speed)
        ld b,a
        jr ac_speed
ac_campaign_speed:
        ld a,(phase)
        cp 7
        ld b,2
        jr c,ac_speed_campaign
        ld b,3
        ld a,(phase)
        cp 12
        jr c,ac_speed_campaign
        ld b,4
ac_speed_campaign:
        ld a,(hard)
        or a
        jr z,ac_loop_speed
        inc b
ac_loop_speed:
        ld a,(loop_n)
        or a
        jr z,ac_speed
        inc b
ac_speed:
        call rnd
        and 3
        jr nz,ac_speed_set
        inc b
ac_speed_set:
        ld a,b
        cp 6
        jr c,ac_speed_safe
        ld a,5
ac_speed_safe:
        ld (ring_speed),a
        call ac_draw_ring
        jp ac_end
ac_move:
        call ac_erase_ring
        ld a,(ring_speed)
        ld b,a
        ld a,(ring_x)
        sub b
        jp c,ac_next
        ld (ring_x),a
        call ac_draw_ring
        ld a,(ring_done)
        or a
        jp nz,ac_end
        ld a,(ring_x)
        cp 41
        jp nc,ac_end
        ld a,1
        ld (ring_done),a
        ld a,(jt)
        cp 7
        jr c,ac_miss
        cp 23
        jr nc,ac_miss
        ld hl,ring_chain
        ld a,(hl)
        cp 30
        jr nc,ac_chain_cap
        inc (hl)
ac_chain_cap:
        ld a,(hl)
        add a,4
        call add_score10
        call draw_chain
        ld a,48
        ld (crowd_react),a
        ld hl,sfx_ring
        call queue_fx
        jp ac_end
ac_miss:
        xor a
        ld (ring_chain),a
        call draw_chain
        ld a,(cheat)
        or a
        jp nz,ac_end
        ld a,(inv)
        or a
        jp nz,ac_end
        ld hl,lives
        dec (hl)
        call draw_lives
        call begin_damage
        ld hl,sfx_hit
        call queue_fx
        jp ac_end
ac_next:
        xor a
        ld (ring_active),a
        ld hl,ring_left
        dec (hl)
        jr z,ac_finish
        call ac_hud
        call rnd
        and 31
        add a,12
        ld (ring_wait),a
        jp ac_end
ac_finish:
        ld a,(runner)
        or a
        jr z,ac_campaign_finish
        ld hl,runner_speed
        ld a,(hl)
        cp 5
        jr nc,ac_runner_next
        inc (hl)
ac_runner_next:
        ld a,10
        ld (ring_left),a
        call ac_hud
        ld a,20
        ld (ring_wait),a
        jp ac_end
ac_campaign_finish:
        ld a,(phase)
        srl a
        add a,8
        ld b,a
ac_perfect:
        ld a,(ring_chain)
        cp b
        jr nz,ac_exit
        ld a,20
        call add_score10
ac_exit:
        xor a
        ld (acro_on),a
        ld (jt),a
        ld (tamed),a
        ld a,1
        ld (lane),a
        ld a,60
        ld (sp_t),a
        ld hl,phase
        inc (hl)
        call update_need
        call ac_reset_scene
        ld hl,sfx_phase
        call queue_fx
ac_end:
        jp frame_end
ac_erase_ring:
        ld a,SAND
        jr ac_ring_attr
ac_draw_ring:
        ld a,(frame)
        and 8
        ld a,HOOP_TOP
        jr z,ac_hoop_frame
        ld a,HOOP_ALT_TOP
ac_hoop_frame:
        ld (ring_fid),a
        cp HOOP_TOP
        ld a,0x72
        jr z,ac_ring_attr
        ld a,0x75
ac_ring_attr:
        ld (sa_t),a
        ld (sa_b),a
        ld a,(ring_x)
        ld c,a
        ld b,15
        ld a,(ring_fid)
        call spr_draw
        ld a,(ring_x)
        ld c,a
        ld b,17
        ld a,(ring_fid)
        inc a
        jp spr_draw
ac_hud:
        ld b,23
        ld c,0
ac_hclear:
        ld hl,tile_blank
        ld a,0x47
        call draw_cell
        inc c
        ld a,c
        cp 16
        jr nz,ac_hclear
        ld a,0x47
        ld (ps_attr),a
        ld hl,s_aros
        ld b,23
        ld c,0
        call print_str
        ld a,(ring_left)
        ld l,a
        ld h,0
        ld b,23
        ld c,7
        call print_num
        jp draw_chain

; ------------------------------------------------------------
rnd:    push bc
        ld a,(seed)
        or a
        rra
        jr nc,rn1
        xor 0xB8
rn1:    ld (seed),a
        ld b,a
        ld a,r
        xor b
        pop bc
        ret

; ------------------------------------------------------------
; un enemigo se escapo sin morir: -30 puntos (nunca por debajo de 0)
sub_score30:
        xor a
        ld (combo),a
        ld hl,(score)
        ld de,3
        or a
        sbc hl,de
        jr nc,ss_1
        ld hl,0
ss_1:   ld (score),hl
        call draw_score
        call draw_combo
        ld hl,sfx_esc
        jp queue_fx

; ------------------------------------------------------------
; A = decenas de puntos
add_score10:
        ld l,a
        ld h,0
        ld de,(score)
        add hl,de
        jr nc,as_1
        ld hl,0xFFFF
as_1:   ld (score),hl
        ld de,(nextlife)
        ld a,d
        or e
        jp z,draw_score
        or a
        sbc hl,de
        jr c,as_2
        ld hl,(nextlife)
        ld de,200
        add hl,de
        jr nc,as_next
        ld hl,0
as_next: ld (nextlife),hl
        ld a,(lives)
        cp 5
        jr nc,as_2
        inc a
        ld (lives),a
        call draw_lives
        ld hl,sfx_life
        call queue_fx
as_2:   jp draw_score

; ------------------------------------------------------------
; Dibujo de celdas y sprites
cell_addr:
        ld a,b
        and 0x18
        or 0x40
        ld d,a
        ld a,b
        rrca
        rrca
        rrca
        and 0xE0
        or c
        ld e,a
        ret

attr_addr:
        ld a,b
        rrca
        rrca
        rrca
        ld l,a
        and 3
        or 0x58
        ld h,a
        ld a,l
        and 0xE0
        or c
        ld l,a
        ret

; B=fila C=col HL=tile A=atributo (conserva BC; HL avanza 8)
draw_cell:
        push hl
        push af
        call attr_addr
        pop af
        ld (hl),a
        call cell_addr
        pop hl
        push bc
        ld b,8
dc_l:   ld a,(hl)
        ld (de),a
        inc hl
        inc d
        djnz dc_l
        pop bc
        ret

; sprite 16x16 con XOR. A=fotograma B=fila C=x (pixeles). Atributos en sa_t / sa_b
spr_draw:
        push af
        ld a,b
        cp 11
        jr c,sd_invalid
        cp 21
        jr nc,sd_invalid
        pop af
        push bc
        ld l,a
        ld h,0
        add hl,hl
        ld de,frm_tab
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,c
        and 7
        ld l,a
        ld h,0
        push de
        ld e,a
        ld d,0
        add hl,hl
        add hl,de
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        pop de
        add hl,de
        ld (sd_ptr),hl
        pop bc
        ld a,c
        rrca
        rrca
        rrca
        and 31
        ld c,a
        ld a,32
        sub c
        cp 3
        jr c,sd_n
        ld a,3
sd_n:   ld (sd_cnt),a
        ld a,(pixel_only)
        or a
        jr nz,sd_pixels
        push bc
        call attr_addr
        ld a,(sa_t)
        ld e,a
        ld a,(sa_b)
        ld d,a
        ld a,(sd_cnt)
        ld b,a
        push hl
sd_a1:  ld (hl),e
        inc hl
        djnz sd_a1
        pop hl
        ld bc,32
        add hl,bc
        ld a,(sd_cnt)
        ld b,a
sd_a2:  ld (hl),d
        inc hl
        djnz sd_a2
        pop bc
sd_pixels: push bc
        call cell_addr
        ld hl,(sd_ptr)
        call draw8
        ld (sd_ptr),hl
        pop bc
        inc b
        call cell_addr
        ld hl,(sd_ptr)
        jp draw8

sd_invalid: pop af
        ret

draw8:  ld a,(sd_cnt)
        cp 3
        jr nz,d8_p
        ld b,8
d8_l:   ld a,(de)
        xor (hl)
        ld (de),a
        inc hl
        inc e
        ld a,(de)
        xor (hl)
        ld (de),a
        inc hl
        inc e
        ld a,(de)
        xor (hl)
        ld (de),a
        inc hl
        dec e
        dec e
        inc d
        djnz d8_l
        ret
d8_p:   ld b,8
d8_pl:  push de
        ld a,(sd_cnt)
        ld c,a
d8_pc:  ld a,(de)
        xor (hl)
        ld (de),a
        inc hl
        inc e
        dec c
        jr nz,d8_pc
        ld a,(sd_cnt)
        ld c,a
        ld a,3
        sub c
        add a,l
        ld l,a
        jr nc,d8_pn
        inc h
d8_pn:  pop de
        inc d
        djnz d8_pl
        ret

; ------------------------------------------------------------
; Pre-desplazamiento de los sprites (8 versiones de 48 bytes por fotograma)
init_sprites:
        ld hl,spr_data
        ld de,SPR_RAM
        ld a,NFRAMES
isp_f:  push af
        ld bc,48
        ldir
        ld b,7
isp_v:  push bc
        push hl
        ld h,d
        ld l,e
        ld bc,-48
        add hl,bc
        ld b,16
isp_r:  ld a,(hl)
        srl a
        ld (de),a
        inc hl
        inc de
        ld a,(hl)
        rra
        ld (de),a
        inc hl
        inc de
        ld a,(hl)
        rra
        ld (de),a
        inc hl
        inc de
        djnz isp_r
        pop hl
        pop bc
        djnz isp_v
        pop af
        dec a
        jr nz,isp_f
        ret

; ------------------------------------------------------------
; Publico animado
crowd_col:           ; C = columna
        ld b,3
cc_l:   ld a,b
        and 1
        ld hl,tile_body0
        jr z,cc_h
        ld hl,tile_head0
cc_h:   ld a,(wv_pose)
        or a
        jr z,cc_p
        ld de,8
        add hl,de
cc_p:   ld a,c
        add a,c
        add a,c
        add a,b
        and 3
        inc a
        or 0x40
        call draw_cell
        inc b
        ld a,b
        cp 9
        jr nz,cc_l
        ret

wave_step:
        ld a,(crowd_react)
        or a
        jr z,wave_normal
        dec a
        ld (crowd_react),a
        jr wave_draw
wave_normal:
        ld a,(boss_on)
        or a
        ret nz
        ld hl,wv_t
        inc (hl)
        bit 0,(hl)
        ret nz
wave_draw:
        ld a,(wv_col)
        ld c,a
        call crowd_col
        ld a,(wv_col)
        inc a
        cp 32
        jr nz,ws_s
        xor a
        ld hl,wv_pose
        ld b,(hl)
        ld c,a
        ld a,1
        sub b
        ld (hl),a
        ld a,c
ws_s:   ld (wv_col),a
        ret

; ------------------------------------------------------------
; Texto
print_ch:
        push hl
        push de
        sub 32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,font
        add hl,de
        ld a,(ps_attr)
        call draw_cell
        pop de
        pop hl
        inc c
        ret

print_str:
        ld a,(hl)
        or a
        ret z
        inc hl
        call print_ch
        jr print_str

print_num:
        ld de,10000
        call pn_d
        ld de,1000
        call pn_d
        ld de,100
        call pn_d
        ld de,10
        call pn_d
        ld a,l
        add a,48
        jp print_ch
pn_d:   ld a,48
pn_1:   or a
        sbc hl,de
        jr c,pn_2
        inc a
        jr pn_1
pn_2:   add hl,de
        jp print_ch

; ------------------------------------------------------------
; HUD
draw_hud:
        ld a,0x47
        ld (ps_attr),a
        ld hl,s_puntos
        ld b,22
        ld c,0
        call print_str
        ld hl,s_vidas
        ld b,22
        ld c,13
        call print_str
        ld hl,s_fase
        ld b,22
        ld c,25
        call print_str
        ld hl,s_latigo
        ld b,23
        ld c,0
        call print_str
        ld hl,s_rec
        ld b,23
        ld c,17
        call print_str
        call draw_score
        call draw_lives
        call draw_phase
        call draw_hi
        call draw_bossbar
        call draw_bar
        jp draw_act

draw_score:
        ld a,0x47
        ld (ps_attr),a
        ld b,22
        ld c,7
        ld hl,(score)
        jp print_score

draw_hi:
        ld a,0x47
        ld (ps_attr),a
        ld b,23
        ld c,21
        ld a,(runner)
        or a
        ld hl,(hiscore)
        jr z,hi_print
        ld hl,(runner_hi)
hi_print: jp print_score

draw_phase:
        ld a,0x47
        ld (ps_attr),a
        ld b,22
        ld c,30
        ld a,(phase)
        cp 10
        jr c,dph_zero
        sub 10
        push af
        ld a,49
        call print_ch
        pop af
        jr dph_1
dph_zero: push af
        ld a,48
        call print_ch
        pop af
dph_1:  add a,48
        jp print_ch

draw_lives:
        ld b,22
        ld c,19
        ld d,0
dl_l:   ld a,(lives)
        cp d
        ld hl,tile_icon
        jr z,dl_b
        jr nc,dl_i
dl_b:   ld hl,tile_blank
dl_i:   ld a,0x42
        push de
        call draw_cell
        pop de
        inc c
        inc d
        ld a,d
        cp 5
        jr nz,dl_l
        ret

draw_bar:
        ld a,(energy)
        ld e,a
        cp 16
        ld a,0x44
        jr nc,db_b
        ld a,0x42
db_b:   ld (db_at),a
        ld c,7
db_l:   ld a,e
        cp 8
        jr c,db_p
        ld a,8
db_p:   push de
        ld l,a
        ld h,0
        ld de,bar_pat
        add hl,de
        ld a,(hl)
        ld hl,tmp_tile
        ld d,8
db_f:   ld (hl),a
        inc hl
        dec d
        jr nz,db_f
        ld b,23
        ld hl,tmp_tile
        ld a,(db_at)
        call draw_cell
        pop de
        ld a,e
        sub 8
        jr nc,db_n
        xor a
db_n:   ld e,a
        inc c
        ld a,c
        cp 15
        jr nz,db_l
        ret

draw_bossbar:
        ld c,27
        ld d,0
dbb_l:  ld a,(boss_on)
        or a
        ld a,0
        jr z,dbb_s
        ; encendida si hp*5 > i*max
        push de
        ld a,d
        ld b,a
        ld a,(boss_max)
        ld e,a
        xor a
        inc b
        dec b
        jr z,dbb_m
dbb_a:  add a,e
        djnz dbb_a
dbb_m:  ld b,a              ; i*max
        call boss_hp5
        pop de
        cp b
        ld a,0
        jr c,dbb_s
        jr z,dbb_s
        ld a,0x50
dbb_s:  push de
        ld b,23
        ld hl,tile_blank
        call draw_cell
        pop de
        inc c
        inc d
        ld a,d
        cp 5
        jr nz,dbb_l
        ret

; A = hp*5 del jefe vivo (0 si no hay)
boss_hp5:
        push ix
        push bc
        ld ix,ENTS
        ld de,ENT_SZ
        ld b,ENT_N
bh_l:   ld a,(ix+E_TYPE)
        cp T_BOSS
        jr z,bh_f
        add ix,de
        djnz bh_l
        pop bc
        pop ix
        xor a
        ret
bh_f:   ld a,(ix+E_HP)
        ld b,a
        add a,a
        add a,a
        add a,b
        pop bc
        pop ix
        ret

; ------------------------------------------------------------
cls:    ld hl,0x4000
        ld de,0x4001
        ld bc,6143
        ld (hl),0
        ldir
        ld hl,0x5800
        ld de,0x5801
        ld bc,767
        ld (hl),0x07
        ldir
        ret

draw_scene:
        call cls
        ld hl,0x5800
        ld b,64
ds_t:   ld a,l
        ld d,a
        rrca
        rrca
        rrca
        rrca
        rrca
        xor d
        and 1
        jr z,ds_t1
        ld a,0x70
        jr ds_t2
ds_t1:  ld a,0x50
ds_t2:  push bc
        ld b,a
        ld a,(phase)
        cp 6
        jr c,ds_roof
        cp 11
        ld a,0x20
        jr c,ds_roof_x
        ld a,0x08
ds_roof_x: xor b
        jr ds_roof_set
ds_roof: ld a,b
ds_roof_set: pop bc
        ld (hl),a
        inc hl
        djnz ds_t
        ld b,2
        ld c,0
ds_f:   ld a,c
        and 3
        ld e,a
        ld d,0
        ld hl,flag_ink
        add hl,de
        ld a,(hl)
        ld hl,tile_flag
        call draw_cell
        inc c
        ld a,c
        cp 32
        jr nz,ds_f
        xor a
        ld (wv_pose),a
        ld (wv_col),a
        ld (wv_t),a
        ld c,0
ds_c:   call crowd_col
        inc c
        ld a,c
        cp 32
        jr nz,ds_c
        ld b,9
        ld c,0
rl_1:   ld hl,tile_rail
        call rail_color
        call draw_cell
        inc b
        ld hl,tile_bars
        call rail_color
        call draw_cell
        dec b
        inc c
        ld a,c
        cp 32
        jr nz,rl_1
        ld hl,0x5960
        ld de,0x5961
        ld bc,351
        ld (hl),SAND
        ldir
        ld b,11
sd_r:   ld c,0
sd_c:   ld a,c
        add a,b
        add a,b
        add a,b
        and 3
        jr nz,sd_s
        ld hl,tile_dots
        ld a,SAND
        call draw_cell
sd_s:   inc c
        ld a,c
        cp 32
        jr nz,sd_c
        inc b
        ld a,b
        cp 22
        jr nz,sd_r
        ret

; ------------------------------------------------------------
; Pantalla de titulo
draw_title:
        call draw_scene
        ld hl,logo_data
        ld b,12
dt_r:   ld c,5
dt_c:   push hl
        ld de,8
        add hl,de
        ld a,(hl)
        pop hl
        call draw_cell
        inc hl
        inc c
        ld a,c
        cp 27
        jr nz,dt_c
        inc b
        ld a,b
        cp 14
        jr nz,dt_r
        ld a,0x72
        ld (ps_attr),a
        ld hl,s_tag
        ld b,15
        ld c,2
        call print_str
        ; muestrario
        ld a,0x72
        ld (sa_t),a
        ld (sa_b),a
        ld a,IMP0
        ld b,16
        ld c,24
        call spr_draw
        ld a,0x70
        ld (sa_t),a
        ld (sa_b),a
        ld a,BAT0
        ld b,16
        ld c,72
        call spr_draw
        ld a,0x73
        ld (sa_t),a
        ld (sa_b),a
        ld a,LION0
        ld b,16
        ld c,120
        call spr_draw
        ld a,0x72
        ld (sa_t),a
        ld (sa_b),a
        ; Miniatura del aro acrobatico actual, exclusivamente para el titulo.
        ld hl,title_hoop_icon
        ld b,16
        ld c,21
        ld a,0x72
        call draw_cell
        inc c
        ld a,0x72
        call draw_cell
        inc b
        dec c
        ld a,0x72
        call draw_cell
        inc c
        ld a,0x72
        call draw_cell
        ld b,16
        ld c,216
        ld a,0x71
        ld (sa_t),a
        ld a,0x70
        ld (sa_b),a
        ld a,P_STAND0
        call spr_draw
        ld a,0x70
        ld (ps_attr),a
        ld hl,s_p10
        ld b,17
        ld c,5
        call print_str
        ld hl,s_p20
        ld b,17
        ld c,11
        call print_str
        ld hl,s_p30
        ld b,17
        ld c,17
        call print_str
        ld hl,s_p50
        ld b,17
        ld c,23
        call print_str
        call draw_menu
        ld a,0x70
        ld (ps_attr),a
        ld hl,s_c2
        ld b,21
        ld c,2
        call print_str
        ld a,0x47
        ld (ps_attr),a
        ld hl,s_rec
        ld b,22
        ld c,2
        call print_str
        ld b,22
        ld c,6
        ld hl,(hiscore)
        call print_score
        ld hl,s_aros
        ld b,22
        ld c,16
        call print_str
        ld b,22
        ld c,22
        ld hl,(runner_hi)
        call print_score
        ld a,0x46
        ld (ps_attr),a
        ld hl,s_cred
        ld b,23
        ld c,6
        jp print_str

draw_menu:
        ld hl,s_go
        ld b,18
        ld d,0
        call menu_row
        ld hl,s_hard_menu
        ld b,19
        ld d,1
        call menu_row
        ld hl,s_menu2
        ld b,20
        ld d,2
menu_row:
        ld a,(menu_choice)
        cp d
        ld a,0x70
        jr nz,menu_row_attr
        ld a,0x46
menu_row_attr:
        ld (ps_attr),a
        ld c,7
        jp print_str

; autodeteccion de Kempston: sin interfaz el puerto 0x1F devuelve el bus flotante
; (0xFF en el borde superior); con interfaz los bits 5-7 son siempre 0
kdetect:
        in a,(0x1F)
        and 0xE0
        ld a,0
        jr nz,kd_1
        inc a
kd_1:   ld b,a
        ld a,(kdet)
        cp b
        ret z
        ld a,b
        ld (kdet),a
        ret

; ------------------------------------------------------------
; Sonido: tabla de (retardo, medios periodos); retardo 0 = silencio de N cuadros; 0xFFFF = fin
queue_fx:
        ld (fx_ptr),hl
        ret

; One short entry per game tick. No HALT or long wait in gameplay audio.
sfx_tick:
        ld hl,(fx_ptr)
        ld a,h
        or l
        ret z
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld (fx_ptr),hl
        ld a,d
        and e
        cp 0xFF
        jr z,fx_end
        ld a,d
        or e
        ret z
        ex de,hl
        ld d,b
        ld e,c
        jp tone
fx_end: ld hl,0
        ld (fx_ptr),hl
        ret

play_seq:
sq_l:   ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld a,d
        and e
        cp 0xFF
        ret z
        push hl
        ld a,d
        or e
        jr z,sq_r
        ex de,hl
        ld d,b
        ld e,c
        call tone
        jr sq_c
sq_r:   halt
        dec bc
        ld a,b
        or c
        jr nz,sq_r
sq_c:   ld a,(sq_abort)
        or a
        jr z,sq_n
        xor a
        in a,(0xFE)
        and 31
        cp 31
        jr nz,sq_x
        ld a,(kdet)
        or a
        jr z,sq_n
        in a,(0x1F)
        and 31
        jr nz,sq_x
sq_n:   pop hl
        jr sq_l
sq_x:   pop hl
        ret

tone:   ld a,(bordr)
        ld (tn_o),a
tn_l:   ld a,(tn_o)
        xor 0x10
        ld (tn_o),a
        out (0xFE),a
        ld b,h
        ld c,l
tn_d:   dec bc
        ld a,b
        or c
        jr nz,tn_d
        dec de
        ld a,d
        or e
        jr nz,tn_l
        ld a,(bordr)
        out (0xFE),a
        ret

; ------------------------------------------------------------
; Variables y tablas
draw_act:
        ld b,11
        ld c,0
act_clear:
        ld hl,tile_blank
        ld a,0x47
        call draw_cell
        inc c
        ld a,c
        cp 32
        jr nz,act_clear
        ld a,0x46
        ld (ps_attr),a
        ld a,(runner)
        or a
        ld hl,s_runner
        jr nz,act_text
        ld a,(acro_on)
        or a
        ld hl,s_act_jump
        jr nz,act_text
        ld a,(boss_on)
        or a
        ld hl,s_act_combat
        jr z,act_text
        ld a,(boss_n)
        cp 1
        ld hl,s_boss1
        jr z,act_text
        cp 2
        ld hl,s_boss2
        jr z,act_text
        ld hl,s_boss3
act_text:
        ld b,11
        ld c,1
        call print_str
        ld a,(demo)
        or a
        jp nz,draw_demo_label
        jp draw_combo
draw_combo:
        ld a,(acro_on)
        or a
        ret nz
        ld a,0x46
        ld (ps_attr),a
        ld b,11
        ld c,29
        ld a,88
        call print_ch
        ld a,(combo)
        add a,48
        jp print_ch
ac_floor_step:
        ld a,(frame)
        and 31
        ld c,a
        ld b,20
        ld a,(frame)
        and 32
        ld hl,tile_acfloor
        jr z,ac_floor_draw
        ld hl,tile_acfloor2
ac_floor_draw:
        ld a,SAND
        jp draw_cell
s_runner: DB "AROS SIN FIN",0
s_act_jump: DB "ACTO ACROBATICO",0
s_act_combat: DB "ACTO DE COMBATE",0
s_boss1: DB "REY DUENDE I: BUFON",0
s_boss2: DB "REY DUENDE II: ILUSIONISTA",0
s_boss3: DB "III: MAESTRO DE CEREMONIAS",0
tile_acfloor2: DB 0xFF,0,0x55,0,0,0,0,0
cheat_steps: DB 0
menu_choice: DB 0
menu_prev: DB 0
select_phase:
        ld hl,start_phase
        inc (hl)
        ld a,(hl)
        cp 15
        jr c,sel_show
        ld (hl),0
sel_show:
        ld a,(hl)
        inc a
        ld l,a
        ld h,0
        ld b,14
        ld c,24
        ld a,0x70
        ld (ps_attr),a
        call print_num
        call wait_release
        jp tt_w
toggle_cheat:
        ld a,(cheat)
        xor 1
        ld (cheat),a
        ld hl,s_cheat_off
        jr z,cheat_show
        ld hl,s_cheat_on
cheat_show:
        ld b,14
        ld c,2
        ld a,0x70
        ld (ps_attr),a
        call print_str
        call wait_release
        jp tt_w
show_ranks:
        call cls
        ld a,0x47
        ld (ps_attr),a
        ld hl,s_ranks
        ld b,3
        ld c,8
        call print_str
        ld hl,rank_table
        ld b,6
rank_show_loop:
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        push bc
        ex de,hl
        ld c,13
        call print_score
        pop bc
        pop hl
        inc b
        ld a,b
        cp 11
        jr nz,rank_show_loop
        ld hl,s_runner_rec
        ld b,14
        ld c,5
        call print_str
        ld hl,(runner_hi)
        ld b,16
        ld c,13
        call print_score
        ld hl,s_return
        ld b,20
        ld c,5
        jp print_str
start_phase: DB 0
cheat: DB 0
s_cheat_on: DB "TRUCO SI",0
s_cheat_off: DB "TRUCO NO",0
s_ranks: DB "TOP 5 FUNCION",0
s_runner_rec: DB "RECORD AROS SIN FIN",0
s_return: DB "PULSA FUEGO O TECLA",0
update_need:
        xor a
        ld (event_n),a
        ld a,(phase)
        srl a
        add a,8
        ld (need),a
        ret
is_acro:
        cp 2
        ret z
        cp 4
        ret z
        cp 7
        ret z
        cp 9
        ret z
        cp 12
        ret z
        cp 14
        ret
fire_run:
        ld a,(boss_n)
        add a,2
        ld b,a
        ld a,(ix+E_X)
        sub b
        jp c,ent_remove
        ld (ix+E_X),a
        call ent_player_check
        ld a,(ix+E_TYPE)
        or a
        ret z
        jp ent_redraw
combo_score:
        push af
        ld hl,combo
        ld a,(hl)
        cp 5
        jr nc,combo_full
        inc (hl)
combo_full:
        ld b,(hl)
        pop af
        ld c,a
        xor a
combo_mul:
        add a,c
        jr c,combo_cap
        djnz combo_mul
        jr combo_add
combo_cap: ld a,255
combo_add:
        push af
        ld a,48
        ld (crowd_react),a
        pop af
        call add_score10
        jp draw_combo
rank_score:
        ld hl,rank_table
        ld b,5
rank_scan:
        ld e,(hl)
        inc hl
        ld d,(hl)
        dec hl
        push hl
        ld hl,(score)
        or a
        sbc hl,de
        pop hl
        jr nc,rank_insert
        inc hl
        inc hl
        djnz rank_scan
        ret
rank_insert:
        ld de,(score)
rank_shift:
        ld c,(hl)
        ld (hl),e
        inc hl
        ld a,(hl)
        ld (hl),d
        inc hl
        ld e,c
        ld d,a
        djnz rank_shift
        ret
; V0.5 presentation and damage. ROM FRAMES advances at 50 Hz (PAL).
player_colors:
        ld a,(death_timer)
        or a
        jr z,pc_alive
        ld a,0x72
        ld l,0x72
        ret
pc_alive:
        ld a,e
        or a
        jr z,pc_normal
        ld a,0x76
        ld l,a
        ret
pc_normal:
        ld a,0x71
        ld l,0x70
        ret
begin_damage:
        call whip_xor
        xor a
        ld (wh_len),a
        ld (wt),a
        ld (jt),a
        ld a,12
        ld (death_timer),a
        ld a,100
        ld (inv),a
        ld a,(0x5C78)
        ld (damage_clock),a
        ld a,80
        ld (crowd_react),a
        jp player_redraw
damage_tick:
        ld a,(0x5C78)
        ld b,a
        ld a,(damage_clock)
        ld c,a
        ld a,b
        ld (damage_clock),a
        sub c
        ld b,a
        ld a,(death_timer)
        or a
        jr z,damage_inv
        sub b
        jr c,damage_done
        jr z,damage_done
        ld (death_timer),a
        ret
damage_done:
        xor a
        ld (death_timer),a
        jp player_redraw
damage_inv:
        ld a,(inv)
        sub b
        jr nc,damage_save
        xor a
damage_save:
        ld (inv),a
        ret
death_frame:
        call player_redraw
        jp frame_end
; Single transient XOR impact, erased before any subsequent update.
spark_start:
        ld a,(ix+E_X)
        ld (spark_x),a
        ld e,(ix+E_LANE)
        ld d,0
        ld hl,lane_row
        add hl,de
        ld a,(hl)
        ld (spark_row),a
        ld a,6
        ld (spark_timer),a
        ret
spark_erase:
        ld a,(spark_drawn)
        or a
        ret z
        xor a
        ld (spark_drawn),a
        ld a,SAND
        jr spark_blit
spark_show:
        ld a,(spark_timer)
        or a
        ret z
        dec a
        ld (spark_timer),a
        ld a,1
        ld (spark_drawn),a
        ld a,0x72
spark_blit:
        ld (sa_t),a
        ld (sa_b),a
        ld a,(spark_row)
        ld b,a
        ld a,(spark_x)
        ld c,a
        ld a,1
        ld (pixel_only),a
        ld a,P_SPARK
        call spr_draw
        xor a
        ld (pixel_only),a
        ret
rail_color:
        ld a,(phase)
        cp 6
        ld a,0x69
        ret c
        ld a,(phase)
        cp 11
        ld a,0x6B
        ret c
        ld a,0x6A
        ret
print_score:
        call print_num
        ld a,48
        jp print_ch
title_idle:
        xor a
        in a,(0xFE)
        and 31
        cp 31
        jr nz,idle_reset
        ld a,(kdet)
        or a
        jr z,idle_count
        in a,(0x1F)
        and 31
        jr nz,idle_reset
idle_count:
        ld hl,(idle_ticks)
        inc hl
        ld (idle_ticks),hl
        ld de,750
        or a
        sbc hl,de
        ret c
        ; discard CALL return before switching into the demo game
        pop hl
        ld a,1
        ld (demo),a
        ld (cheat),a
        xor a
        ld (start_phase),a
        ld (hard),a
        ld (runner),a
        ld (ctl),a
        ld hl,1000
        ld (demo_ticks),hl
        jp new_game
idle_reset:
        ld hl,0
        ld (idle_ticks),hl
        ret
draw_demo_label:
        ld a,0x46
        ld (ps_attr),a
        ld hl,s_demo
        ld b,11
        ld c,1
        jp print_str
demo_input:
        ld a,(inp)
        or a
        jr nz,demo_exit
        xor a
        in a,(0xFE)
        and 31
        cp 31
        jr nz,demo_exit
        ld a,(kdet)
        or a
        jr z,demo_count
        in a,(0x1F)
        and 31
        jr nz,demo_exit
demo_count:
        ld hl,(demo_ticks)
        dec hl
        ld (demo_ticks),hl
        ld a,h
        or l
        jr z,demo_exit
        ld a,(acro_on)
        or a
        jr nz,demo_acro
        ld ix,ENTS
        ld b,ENT_N
        ld c,255
        ld d,1
demo_scan:
        ld a,(ix+E_TYPE)
        or a
        jr z,demo_next
        cp T_HEART
        jr nc,demo_next
        ld a,(ix+E_X)
        cp c
        jr nc,demo_next
        cp 42
        jr c,demo_next
        ld c,a
        ld d,(ix+E_LANE)
demo_next:
        push de
        ld de,ENT_SZ
        add ix,de
        pop de
        djnz demo_scan
        ld a,(lane)
        cp d
        ld a,4
        jr z,demo_set
        ld a,8
        jr nc,demo_set
        ld a,16
demo_set:
        ld (inp),a
        ret
demo_acro:
        ld a,(ring_active)
        or a
        ret z
        ld a,(ring_x)
        cp 76
        ret nc
        cp 48
        ret c
        ld a,4
        jr demo_set
demo_exit:
        pop hl
        ld a,(kdet)
        ld (ctl),a
        call wait_release
        jp title
draw_chain:
        ld a,(demo)
        or a
        ret nz
        ld a,0x46
        ld (ps_attr),a
        ld hl,s_chain
        ld b,11
        ld c,23
        call print_str
        ld a,(ring_chain)
        ld l,a
        ld h,0
        ld de,10
        call pn_d
        ld a,l
        add a,48
        jp print_ch
s_chain: DB "RACHA ",0
s_demo: DB "DEMOSTRACION AUTOMATICA",0
demo: DB 0
idle_ticks: DW 0
demo_ticks: DW 0
death_timer: DB 0
damage_clock: DB 0
celebrate: DB 0
spark_timer: DB 0
spark_drawn: DB 0
spark_x: DB 0
spark_row: DB 0
pixel_only: DB 0

runner: DB 0
hard: DB 0
runner_hi: DW 0
runner_speed: DB 2
loop_n: DB 0
combo: DB 0
crowd_react: DB 0
event_n: DB 0
event_type: DB 1
rank_table: DW 0,0,0,0,0
ps_attr:    DB 0x47
bordr:      DB 0
inp:        DB 0
ctl:        DB 0
kdet:       DB 0xFF
px:         DB 40
lane:       DB 1
jt:         DB 0
wt:         DB 0
mvcd:       DB 0
pan:        DB 0
inv:        DB 0
energy:     DB 64
lives:      DB 3
phase:      DB 1
tamed:      DB 0
need:       DB 8
frame:      DB 0
sp_t:       DB 60
pending:    DB 0
fx_ptr:     DW 0
boss_on:    DB 0
boss_n:     DB 0
boss_max:   DB 8
boss_ln:    DB 1
seed:       DB 0x5A
wv_t:       DB 0
wv_col:     DB 0
wv_pose:    DB 0
score:      DW 0
hiscore:    DW 0
nextlife:   DW 200
pl_dx:      DB 0
pl_drow:    DB 0
pl_dfid:    DB 0xFF
pl_dfl:     DB 0
wh_len:     DB 0
wh_col:     DB 0
wh_mask:    DB 0xFF
wh_tip2:    DB 0
sa_t:       DB 0
sa_b:       DB 0
sd_ptr:     DW 0
sd_cnt:     DB 3
k_type:     DB 0
k_x:        DB 0
k_lane:     DB 0
er_at:      DB 0
er_ab:      DB 0
db_at:      DB 0
tn_o:       DB 0
sq_abort:   DB 0
tmp_tile:   DB 0,0,0,0,0,0,0,0

lane_row:   DB 12,15,18
whip_len:   DB 1,2,4,5,6,7,7,7,6,5,3,1
bar_pat:    DB 0x00,0x80,0xC0,0xE0,0xF0,0xF8,0xFC,0xFE,0xFF
flag_ink:   DB 0x42,0x46,0x44,0x45
unlock:     DB 1,2,3,4
type_map:   DB T_IMP,T_RING,T_BAT,T_LION
; atributo sup, atributo inf, fotograma A, fotograma B, desplazamiento de fila, golpes, puntos/10, -
type_tab:   DB 0x72,0x72,IMP0,IMP1,0,1,1,0
            DB 0x70,0x70,BAT0,BAT1,0,1,2,0
            DB 0x73,0x73,LION0,LION1,0,3,3,0
            DB 0x72,0x72,RING0,RING1,0,1,5,0
            DB 0x72,0x72,BOSS_L0,BOSS_L1,0,8,50,0
            DB 0x72,0x72,HEART,HEART,0,1,0,0
            DB 0x75,0x75,POTION,POTION,0,1,0,0
            DB 0x72,0x76,FIRE0,FIRE1,0,1,0,0
; velocidad base y por fase (8.8)
spd_tab:    DW 0x00E6,0x000E
            DW 0x0100,0x0010
            DW 0x00B4,0x0010
            DW 0x0180,0x0014
            DW 0,0
            DW 0,0
            DW 0,0
            DW 0x0280,0x0010

acro_on: DB 0
acro_request: DB 0
ring_active: DB 0
ring_done: DB 0
ring_left: DB 0
ring_wait: DB 0
ring_x: DB 0
ring_fid: DB HOOP_TOP
ring_speed: DB 2
ring_chain: DB 0
jump_latch: DB 0
dir_cost: DB 0
dir_mask: DB 0
dir_count: DB 0
dir_lane: DB 0
dir_type: DB 0
last_lane: DB 0
last_type: DB 0
dir_weights: DB 1,2,3,2
dir_bits: DB 1,2,4
s_acro: DB "ACROBACIA - FUEGO",0
tile_acfloor: DB 0xFF,0,0xAA,0,0,0,0,0
s_aros: DB "AROS  ",0
s_puntos:   DB "PUNTOS",0
s_vidas:    DB "VIDAS",0
s_fase:     DB "FASE",0
s_latigo:   DB "LATIGO",0
s_rec:      DB "REC",0
s_pausa:    DB "** PAUSA **",0
s_over:     DB "FIN DEL JUEGO",0
s_newrec:   DB "NUEVO RECORD!",0
s_win1:     DB "[BRAVO! FIN DE FUNCION",0
s_win2:     DB "FUEGO: OTRA FUNCION",0
s_tag:      DB "DOMA A LOS DUENDES SATANICOS",0
s_p10:      DB "10",0
s_p20:      DB "20",0
s_p30:      DB "30",0
title_hoop_icon:
        DB 3,15,15,28,24,56,56,48,224,240,120,60,28,12,12,4,48,56,56,24,28,15,15,3,4,12,12,28,60,120,240,224
s_p50:      DB "50+",0
s_go:       DB "      NORMAL      ",0
s_hard_menu: DB "     HARDCORE     ",0
s_menu2: DB "   AROS SIN FIN   ",0
s_k0:       DB "KEMPSTON: NO DETECTADO",0
s_k1:       DB "KEMPSTON: DETECTADO   ",0
s_c1:       DB "O P MOVER   Q A CARRIL",0
s_c2:       DB "Q/A O MANDO - ESPACIO/FUEGO",0
s_cred:     DB "@ 2026 TONY C. WARE",0
