; Shared second-form combat. All screen coordinates are character cells.
giant_enter:
        xor a
        ld (giant_request),a
        ld (wt),a
        ld (wh_len),a
        ld (jt),a
        ld (spark_timer),a
        ld (spark_drawn),a
        ld (giant_attack),a
        ld (giant_flash),a
        ld (giant_line),a
        ld (giant_shots),a
        ld (giant_shots+2),a
        ld (giant_shots+4),a
        ld a,1
        ld (giant_on),a
        ld a,2
        ld (lane),a
        ld a,112
        ld (px),a
        ld a,64
        ld (energy),a
        ld a,(boss_n)
        add a,a
        add a,a
        add a,8
        ld (boss_max),a
        ld (giant_hp),a
        ld a,8
        ld (giant_wait),a
        ld a,4
        ld (giant_tick),a
        call ac_reset_scene
        ; Replace audience and rail with giant mask, keep circus roof.
        ld b,2
giant_bgrow:
        ld c,0
giant_bgcol:
        ld hl,tile_blank
        ld a,0x47
        call draw_cell
        inc c
        ld a,c
        cp 32
        jr nz,giant_bgcol
        inc b
        ld a,b
        cp 11
        jr nz,giant_bgrow
        ld a,(boss_n)
        ld hl,giant_art1
        cp 1
        jr z,giant_draw
        ld hl,giant_art2
        cp 2
        jr z,giant_draw
        ld hl,giant_art3
giant_draw:
        ld b,2
giant_artrow:
        ld c,8
giant_artcol:
        push hl
        ld de,8
        add hl,de
        ld a,(hl)
        pop hl
        call draw_cell
        inc hl
        inc c
        ld a,c
        cp 24
        jr nz,giant_artcol
        inc b
        ld a,b
        cp 11
        jr nz,giant_artrow
        ld b,11
giant_floorrow:
        ld c,0
giant_floorcol:
        ld hl,tile_blank
        ld a,SAND
        call draw_cell
        inc c
        ld a,c
        cp 32
        jr nz,giant_floorcol
        inc b
        ld a,b
        cp 18
        jr nz,giant_floorrow
        ld hl,s_giant1
        ld a,(boss_n)
        cp 1
        jr z,giant_label
        ld hl,s_giant2
        cp 2
        jr z,giant_label
        ld hl,s_giant3
giant_label:
        ld b,21
        ld c,1
        ld a,0x46
        ld (ps_attr),a
        call print_str
        ld hl,sfx_boss
        call queue_fx
        jp frame_end

giant_frame:
        ; Erase previous whip before updating projectiles or Tony.
        call giant_whip_erase
        ld a,(boss_n)
        cp 4
        call z,rodas_stars_tick
        ld a,(giant_flash)
        or a
        jr z,giant_flash_done
        dec a
        ld (giant_flash),a
        call z,giant_face_flash
giant_flash_done:
        ld a,(giant_attack)
        or a
        jr z,giant_move
        dec a
        ld (giant_attack),a
giant_move:
        ld a,(inp)
        ld b,a
        ld a,(px)
        bit 0,b
        jr z,giant_right
        cp 8
        jr c,giant_right
        sub 2
giant_right:
        bit 1,b
        jr z,giant_moved
        cp 232
        jr nc,giant_moved
        add a,2
giant_moved:
        ld (px),a
        ld hl,pan
        inc (hl)
        ld a,(inp)
        and 4
        jr z,giant_update
giant_fire:
        ld a,(giant_attack)
        or a
        jr nz,giant_update
        ld a,(energy)
        cp 16
        jr c,giant_update
        sub 16
        ld (energy),a
        call draw_bar
        ld a,8
        ld (giant_attack),a
        ld hl,sfx_whip
        call queue_fx
        ; Hit any point of the central mask, with wide forgiving windows.
        ld a,(px)
        add a,13
        cp 96
        jr c,giant_update
        cp 160
        jr nc,giant_update
        ld hl,giant_hp
        dec (hl)
        jp z,giant_win
        call draw_bossbar
        call giant_face_flash
        ld a,4
        ld (giant_flash),a
        ld hl,sfx_hurt
        call queue_fx
giant_update:
        call player_redraw
        ld hl,giant_tick
        dec (hl)
        jr nz,giant_render
        ld a,5
        ld b,a
        ld a,(boss_n)
        cp 1
        jr z,giant_period
        dec b
        cp 2
        jr z,giant_period
        dec b
giant_period:
        ld a,(hard)
        or a
        jr z,giant_period_set
        dec b
giant_period_set:
        ld a,b
        ld (giant_tick),a
        ld ix,giant_shots
        ld b,3
giant_shot_loop:
        push bc
        call giant_shot_step
        ld de,2
        add ix,de
        pop bc
        djnz giant_shot_loop
        ld a,(death_timer)
        or a
        jp nz,frame_end
        ld hl,giant_wait
        dec (hl)
        jr nz,giant_render
        call giant_spawn
        ; Pulpoth occasionally sends a second shot in its enraged phase.
        ld a,(boss_n)
        cp 3
        jr c,giant_render
        ld b,11
        cp 4
        jr nz,giant_rage_limit
        ld b,14
giant_rage_limit:
        ld a,(giant_hp)
        cp b
        jr nc,giant_render
        call rnd
        and 1
        call z,giant_spawn
giant_render:
        ld a,(giant_attack)
        or a
        call nz,giant_whip_draw
        jp frame_end

; Projectiles share the existing fire motif, with 8x8 cells and vertical motion.
; Rows 12..17 never overlap the player sprite (row 18).
giant_shot_step:
        ld a,(ix+0)
        or a
        ret z
        ld b,a
        ld c,(ix+1)
        ld hl,tile_blank
        call giant_background
        call draw_cell
        inc (ix+0)
        ld a,(ix+0)
        cp 18
        jr nc,giant_shot_end
        ld b,a
        ld c,(ix+1)
        ld hl,giant_fire_tile
        call giant_fire_attr
        jp draw_cell
giant_shot_end:
        ld (ix+0),0
        ld a,(inv)
        or a
        ret nz
        ld a,(death_timer)
        or a
        ret nz
        ld a,(ix+1)
        add a,a
        add a,a
        add a,a
        ld b,a
        ld a,(px)
        add a,8
        sub b
        add a,8
        cp 17
        ret nc
        ld a,(lives)
        or a
        ret z
        dec a
        ld (lives),a
        xor a
        ld (combo),a
        ld (giant_attack),a
        call draw_lives
        call begin_damage
        ld hl,sfx_hit
        jp queue_fx

giant_spawn:
        ; Random interval with minimum gap, scaled by king and loop.
        call rnd
        and 3
        add a,5
        ld b,a
        ld a,(boss_n)
        cp 1
        jr nz,giant_delay2
        inc b
        inc b
giant_delay2:
        ld a,(loop_n)
        or a
        jr z,giant_delay3
        dec b
giant_delay3:
        ld a,(boss_n)
        cp 3
        jr c,giant_delay4
        ld a,(giant_hp)
        cp 11
        jr nc,giant_delay4
        dec b
giant_delay4:
        ld a,b
        ld (giant_wait),a
        ld ix,giant_shots
        ld b,3
giant_find:
        ld a,(ix+0)
        or a
        jr z,giant_slot
        ld de,2
        add ix,de
        djnz giant_find
        ret
giant_slot:
        ; Mouth of the jester, three eye columns of the skull, all eight arms
        ; and face of Pulpoth. Jitter inside each origin band.
        ld a,(boss_n)
        cp 1
        jr nz,giant_origin2
        call rnd
        and 7
        add a,12
        jr giant_origin_set
giant_origin2:
        cp 2
        jr nz,giant_origin3
        call rnd
        and 3
        cp 3
        jr nz,giant_eye_ok
        ld a,1
giant_eye_ok:
        add a,a
        add a,a
        add a,12
        ld c,a
        call rnd
        and 1
        add a,c
        jr giant_origin_set
giant_origin3:
        ld a,(boss_n)
        cp 4
        jr z,rodas_origin
        call rnd
        and 15
        add a,8
        jr giant_origin_set
rodas_origin:
        ; Four weapon modules, plus a shot aimed at Tony's current column.
        call rnd
        and 7
        cp 4
        jr nc,rodas_aim
        ld e,a
        ld d,0
        ld hl,rodas_origins
        add hl,de
        ld a,(hl)
        jr giant_origin_set
rodas_aim:
        ld a,(px)
        add a,8
        rrca
        rrca
        rrca
        and 31
        cp 8
        jr nc,rodas_aim_high
        ld a,8
rodas_aim_high:
        cp 24
        jr c,giant_origin_set
        ld a,23
giant_origin_set:
        ld c,a
        ; Avoid overlapping active columns.
        ld a,(giant_shots)
        or a
        jr z,giant_check2
        ld a,(giant_shots+1)
        cp c
        ret z
giant_check2:
        ld a,(giant_shots+2)
        or a
        jr z,giant_check3
        ld a,(giant_shots+3)
        cp c
        ret z
giant_check3:
        ld a,(giant_shots+4)
        or a
        jr z,giant_spawn_ok
        ld a,(giant_shots+5)
        cp c
        ret z
giant_spawn_ok:
        ld (ix+0),12
        ld (ix+1),c
        ld b,12
        ld hl,giant_fire_tile
        call giant_fire_attr
        jp draw_cell

; XOR a vertical lash in the clear strip, leaving projectile tiles intact.
giant_whip_draw:
        ld a,(px)
        add a,13
        ld c,a
        and 7
        ld b,a
        ld a,0x80
        inc b
        dec b
        jr z,giant_mask_ready
giant_mask_shift:
        srl a
        djnz giant_mask_shift
giant_mask_ready:
        ld (giant_mask),a
        ld a,c
        rrca
        rrca
        rrca
        and 31
        ld (giant_col),a
        ld a,1
        ld (giant_line),a
        jr giant_whip_xor
giant_whip_erase:
        ld a,(giant_line)
        or a
        ret z
        xor a
        ld (giant_line),a
giant_whip_xor:
        ld a,(giant_col)
        ld c,a
        ld b,11
giant_whip_row:
        call cell_addr
        push bc
        ld a,(giant_mask)
        ld h,a
        ld b,8
giant_whip_pixel:
        ld a,(de)
        xor h
        ld (de),a
        inc d
        djnz giant_whip_pixel
        pop bc
        inc b
        ld a,b
        cp 18
        jr nz,giant_whip_row
        ret

; Flash only the mask, never alter its pixel data or the player area.
giant_face_flash:
        ld hl,0x5848
        ld b,9
        ld a,(boss_n)
        cp 4
        jr nz,giant_flash_row
        ld hl,0x5808
        ld b,11
giant_flash_row:
        push bc
        ld b,16
giant_flash_col:
        ld a,(hl)
        xor 0x40
        ld (hl),a
        inc hl
        djnz giant_flash_col
        ld de,16
        add hl,de
        pop bc
        djnz giant_flash_row
        ret

giant_win:
        call player_redraw
        call giant_whip_draw
        ld hl,sfx_hit
        call queue_fx
        ld b,6
giant_burst:
        push bc
        call giant_face_flash
        ld a,2
        out (0xFE),a
        halt
        halt
        call sfx_tick
        xor a
        out (0xFE),a
        halt
        halt
        pop bc
        djnz giant_burst
        ld a,100
        call add_score10
        ld a,(boss_n)
        cp 3
        jp z,rodas_enter
        xor a
        ld (giant_on),a
        ld (giant_attack),a
        ld (giant_line),a
        ld (giant_hp),a
        ld (boss_on),a
        ld a,1
        ld (lane),a
        ld a,40
        ld (px),a
        call ac_reset_scene
        call boss_dead_original
        jp frame_end

giant_on: DB 0
giant_request: DB 0
giant_hp: DB 0
giant_attack: DB 0
giant_flash: DB 0
giant_mask: DB 0
giant_line: DB 0
giant_col: DB 0
giant_wait: DB 0
giant_tick: DB 0
giant_shots: DB 0,0,0,0,0,0
giant_fire_tile: DB 0x10,0x38,0x38,0x7C,0x7E,0x7E,0x3C,0x18
s_giant1: DB "BUFON: FORMA INFERNAL",0
s_giant2: DB "ILUSIONISTA: FORMA REAL",0
s_giant3: DB "PULPOTH: DIOS DEL CIRCO",0


; RODAS II: original Neptuno Ataca ZX bitmap, shared vertical combat.
; Stars live outside the projectile strip and above the player.
rodas_enter:
        xor a
        ld (giant_attack),a
        ld (giant_line),a
        ld (giant_flash),a
        ld (giant_shots),a
        ld (giant_shots+2),a
        ld (giant_shots+4),a
        ld (spark_timer),a
        ld (spark_drawn),a
        ld (inv),a
        ld (bordr),a
        out (0xFE),a
        ld hl,0
        ld (fx_ptr),hl
        ld a,4
        ld (boss_n),a
        ld a,26
        ld (boss_max),a
        ld (giant_hp),a
        ld a,1
        ld (boss_on),a
        call cls
        ld a,0xFF
        ld (pl_dfid),a
        call player_redraw
        ld b,200
rodas_silence:
        halt
        djnz rodas_silence
        xor a
        ld (rodas_star_offset),a
        ld a,1
        ld (rodas_intro_flag),a
        ld b,16
rodas_intro:
        push bc
        call rodas_stars_step
        halt
        halt
        ; Low mechanical pulse, swept by the entrance counter.
        pop bc
        push bc
        ld a,b
        add a,a
        add a,70
        ld l,a
        ld h,0
        ld de,32
        call tone
        call rnd
        and 63
        add a,35
        ld l,a
        ld h,0
        ld de,16
        call tone
        pop bc
        djnz rodas_intro
        ; Remove stars in central space before displaying the original ship.
        call rodas_star_row_start
        ld hl,tile_blank
        call rodas_star_pass
        xor a
        ld (rodas_intro_flag),a
        call rodas_stars_step
        ld hl,giant_art4
        ld b,0
rodas_artrow:
        ld c,8
rodas_artcol:
        push hl
        ld de,8
        add hl,de
        ld a,(hl)
        pop hl
        call draw_cell
        inc hl
        inc c
        ld a,c
        cp 24
        jr nz,rodas_artcol
        inc b
        ld a,b
        cp 11
        jr nz,rodas_artrow
        call draw_hud
        ; draw_act writes row 11; keep the lash's clear strip.
        ld b,11
        ld c,0
rodas_clear_label:
        ld hl,tile_blank
        ld a,0x47
        call draw_cell
        inc c
        ld a,c
        cp 32
        jr nz,rodas_clear_label
        ld hl,s_rodas
        ld b,21
        ld c,11
        ld a,0x46
        ld (ps_attr),a
        call print_str
        ld a,8
        ld (giant_wait),a
        ld a,3
        ld (giant_tick),a
        ld hl,sfx_boss
        call queue_fx
        jp frame_end

rodas_stars_tick:
        ld a,(frame)
        and 1
        ret nz
rodas_stars_step:
        call rodas_star_row_start
        ld hl,tile_blank
        call rodas_star_pass
        ld a,(rodas_star_offset)
        inc a
        and 127
        ld (rodas_star_offset),a
        ld hl,rodas_star_tile
        ld b,8
        xor a
rodas_star_zero:
        ld (hl),a
        inc hl
        djnz rodas_star_zero
        ld a,(rodas_star_offset)
        and 7
        ld e,a
        ld d,0
        ld hl,rodas_star_tile
        add hl,de
        ld (hl),0x10
        call rodas_star_row_start
        ld hl,rodas_star_tile
        jr rodas_star_pass
rodas_star_row_start:
        ld a,(rodas_star_offset)
        srl a
        srl a
        srl a
        ld (rodas_star_row),a
        ret
rodas_star_pass:
        ld (rodas_star_ptr),hl
        ld c,0
rodas_star_loop:
        ld a,(rodas_star_row)
        ld b,a
        ld hl,(rodas_star_ptr)
        ld a,0x47
        call draw_cell
        ld a,(rodas_star_row)
        add a,3
        and 15
        ld (rodas_star_row),a
        inc c
        ld a,c
        cp 8
        jr nz,rodas_star_next
        ld a,(rodas_intro_flag)
        or a
        jr nz,rodas_star_next
        ld c,24
rodas_star_next:
        ld a,c
        cp 32
        jr nz,rodas_star_loop
        ret

giant_background:
        ld a,(boss_n)
        cp 4
        ld a,SAND
        ret nz
        ld a,0x47
        ret
giant_fire_attr:
        ld a,(boss_n)
        cp 4
        ld a,0x72
        ret nz
        ld a,0x42
        ret
rodas_intro_flag: DB 0
rodas_star_offset: DB 0
rodas_star_row: DB 0
rodas_star_ptr: DW 0
rodas_star_tile: DB 0,0,0,0x10,0,0,0,0
rodas_origins: DB 9,13,18,22
s_rodas: DB "RODAS II",0
