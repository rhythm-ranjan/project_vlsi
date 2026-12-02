# Rebuilds DRC-clean 4-bit Static CMOS CLA Generator (76T)
# Exact match to pre/cla_gen.cir sizing:
#   PDN W_N = 12, 24, 36, 48, 60L | PUN W_P = 48, 72, 96, 120L
#   Output Inverters: C1=12/24, C2=14/28, C3=16/32, C4=20/40 (L=2L)

load cla_gen_cmos_fixed
select top cell
delete

proc pbox {layer x1 y1 x2 y2} {
    box $x1 $y1 $x2 $y2
    paint $layer
}

proc add_pc {x1 y1 x2 y2} {
    pbox polysilicon [expr {$x1 - 1}] [expr {$y1 - 1}] [expr {$x2 + 1}] [expr {$y2 + 1}]
    pbox polycontact $x1 $y1 $x2 $y2
}

proc add_lbl {name layer x1 y1 x2 y2} {
    box $x1 $y1 $x2 $y2
    label $name c $layer
}

# Signal -> Horizontal Metal2 Bus Y-coordinate (9 tracks, pitch=8L)
array set sig_y {
    C0  94
    P0 102
    G0 110
    P1 118
    G1 126
    P2 134
    G2 142
    P3 150
    G3 158
}

proc build_stage {x0 groups wp inv_wn inv_wp out_name} {
    global sig_y

    set num_g [llength $groups]
    set yp_bot 186
    set yp_top [expr {$yp_bot + $wp}]
    set y_top_bar [expr {$yp_top + 6}]
    set y_bot_bar 172

    set xg $x0
    set g_idx 1
    set pdn_first_x -1
    set top_bar_x1 -1
    set bot_bar_x1 -1

    foreach grp $groups {
        set k [llength $grp]
        set yn_bot 10
        set yn_top [expr {$yn_bot + 12 * $k}]
        set g_end [expr {$xg + 10 * $k + 8}]

        # --- PDN (k series NMOS) ---
        pbox ndiffusion $xg $yn_bot $g_end $yn_top
        pbox ndcontact [expr {$xg + 2}] $yn_bot [expr {$xg + 6}] $yn_top
        pbox metal1    [expr {$xg + 2}] 4       [expr {$xg + 6}] $yn_bot

        set rx1 [expr {$xg + 10 * $k + 2}]
        set rx2 [expr {$rx1 + 4}]
        pbox ndcontact $rx1 $yn_bot $rx2 $yn_top
        pbox metal1    $rx1 $yn_top $rx2 74
        if {$pdn_first_x < 0} { set pdn_first_x $rx1 }

        # --- PUN (k parallel PMOS in continuous diff strip) ---
        pbox pdiffusion $xg $yp_bot $g_end $yp_top
        for {set c 0} {$c <= $k} {incr c} {
            set cx1 [expr {$xg + 2 + 10 * $c}]
            set cx2 [expr {$cx1 + 4}]
            pbox pdcontact $cx1 $yp_bot $cx2 $yp_top

            if {$g_idx == 1} {
                if {$c == 0} {
                    # Group 1 source -> VDD
                    pbox metal1 $cx1 $yp_top $cx2 322
                } else {
                    # Group 1 drain -> bottom bar n_p1
                    pbox metal1 $cx1 [expr {$y_bot_bar + 4}] $cx2 $yp_bot
                    set bot_bar_x1 $cx1
                }
            } elseif {[expr {$g_idx % 2}] == 0} {
                # Even group (2 or 4): even contacts -> bottom bar, odd -> top bar
                if {[expr {$c % 2}] == 0} {
                    pbox metal1 $cx1 [expr {$y_bot_bar + 4}] $cx2 $yp_bot
                    if {$c == $k} {
                        pbox metal1 $bot_bar_x1 $y_bot_bar $cx2 [expr {$y_bot_bar + 4}]
                    }
                } else {
                    pbox metal1 $cx1 $yp_top $cx2 $y_top_bar
                    if {$c == 1} { set top_bar_x1 $cx1 }
                }
            } else {
                # Odd group (3 or 5): even contacts -> top bar, odd -> bottom bar
                if {[expr {$c % 2}] == 0} {
                    pbox metal1 $cx1 $yp_top $cx2 $y_top_bar
                    if {$c == [expr {$k - 1}]} {
                        pbox metal1 $top_bar_x1 $y_top_bar $cx2 [expr {$y_top_bar + 4}]
                    }
                } else {
                    pbox metal1 $cx1 [expr {$y_bot_bar + 4}] $cx2 $yp_bot
                    if {$c == 1} { set bot_bar_x1 $cx1 }
                }
            }
        }

        # --- Shared vertical polysilicon gates + Metal1/Via1 taps to global Metal2 bus ---
        set i 0
        foreach sig $grp {
            set gx [expr {$xg + 8 + 10 * $i}]
            pbox polysilicon $gx 8 [expr {$gx + 2}] [expr {$yp_top + 2}]
            add_pc [expr {$gx - 1}] 84 [expr {$gx + 3}] 88

            set yt $sig_y($sig)
            pbox metal1    [expr {$gx - 1}] 88  [expr {$gx + 3}] [expr {$yt + 4}]
            pbox m2contact [expr {$gx - 1}] $yt [expr {$gx + 3}] [expr {$yt + 4}]
            incr i
        }

        set xg [expr {$g_end + 6}]
        incr g_idx
    }

    # --- Internal nC vertical trunk connecting PDN + PUN + Output Inverter ---
    set x_nc [expr {$xg - 2}]
    pbox metal1 $pdn_first_x 74 [expr {$x_nc + 4}] 78

    if {[expr {$num_g % 2}] == 0} {
        # Carry 1 or Carry 3: PUN output is on top bar
        pbox metal1 $top_bar_x1 $y_top_bar [expr {$x_nc + 4}] [expr {$y_top_bar + 4}]
        pbox metal1 $x_nc 74 [expr {$x_nc + 4}] [expr {$y_top_bar + 4}]
    } else {
        # Carry 2 or Carry 4: PUN output is on bottom bar
        pbox metal1 $bot_bar_x1 $y_bot_bar [expr {$x_nc + 4}] [expr {$y_bot_bar + 4}]
        pbox metal1 $x_nc 74 [expr {$x_nc + 4}] [expr {$y_bot_bar + 4}]
    }

    # --- Output Inverter ---
    set inv_gx [expr {$x_nc + 18}]
    set inv_yn_top [expr {10 + $inv_wn}]
    set inv_yp_top [expr {$yp_bot + $inv_wp}]

    pbox ndiffusion [expr {$inv_gx - 8}] 10      [expr {$inv_gx + 10}] $inv_yn_top
    pbox ndcontact  [expr {$inv_gx - 6}] 10      [expr {$inv_gx - 2}]  $inv_yn_top
    pbox ndcontact  [expr {$inv_gx + 4}] 10      [expr {$inv_gx + 8}]  $inv_yn_top

    pbox pdiffusion [expr {$inv_gx - 8}] $yp_bot [expr {$inv_gx + 10}] $inv_yp_top
    pbox pdcontact  [expr {$inv_gx - 6}] $yp_bot [expr {$inv_gx - 2}]  $inv_yp_top
    pbox pdcontact  [expr {$inv_gx + 4}] $yp_bot [expr {$inv_gx + 8}]  $inv_yp_top

    # Inverter gate poly + connection to nC
    pbox polysilicon $inv_gx 8 [expr {$inv_gx + 2}] [expr {$inv_yp_top + 2}]
    add_pc [expr {$x_nc + 8}] 84 [expr {$x_nc + 12}] 88
    pbox polysilicon [expr {$x_nc + 13}] 85 $inv_gx 87
    pbox metal1 [expr {$x_nc + 4}] 84 [expr {$x_nc + 8}] 88

    # Inverter VDD, GND, and Output Ck
    pbox metal1 [expr {$inv_gx - 6}] 4           [expr {$inv_gx - 2}] 10
    pbox metal1 [expr {$inv_gx - 6}] $inv_yp_top [expr {$inv_gx - 2}] 322
    pbox metal1 [expr {$inv_gx + 4}] $inv_yn_top [expr {$inv_gx + 8}] $yp_bot
    add_lbl $out_name metal1 [expr {$inv_gx + 5}] 50 [expr {$inv_gx + 7}] 52

    return [expr {$inv_gx + 10}]
}

# =========================================================
# BUILD ALL 4 CARRY STAGES IN ONE ROW
# =========================================================
set x1_end [build_stage 12  {{G0} {P0 C0}}                                      48 12 24 C1]
set x2_end [build_stage [expr {$x1_end + 12}] {{G1} {P1 G0} {P1 P0 C0}}         72 14 28 C2]
set x3_end [build_stage [expr {$x2_end + 12}] {{G2} {P2 G1} {P2 P1 G0} {P2 P1 P0 C0}} 96 16 32 C3]
set x4_end [build_stage [expr {$x3_end + 12}] {{G3} {P3 G2} {P3 P2 G1} {P3 P2 P1 G0} {P3 P2 P1 P0 C0}} 120 20 40 C4]

set x_max [expr {$x4_end + 8}]

# --- Global N-Well, VDD Rail, GND Rail & Substrate/Well Ties ---
pbox nwell  4 180 $x_max 332
pbox metal1 0   0 $x_max   4
pbox metal1 0 322 $x_max 326

foreach tx {12 108 248 442 660} {
    pbox psubstratepcontact $tx   0 [expr {$tx + 4}]   4
    pbox nsubstratencontact $tx 322 [expr {$tx + 4}] 326
}

add_lbl "gnd" metal1 20   1 28   3
add_lbl "vdd" metal1 20 323 28 325

# --- 9 Continuous Horizontal Metal2 Global Input Buses ---
foreach {sig y} [array get sig_y] {
    pbox metal2 0 $y $x_max [expr {$y + 4}]
    add_lbl $sig metal2 2 [expr {$y + 1}] 8 [expr {$y + 3}]
}

drc catchup
puts "=== CLA_GEN DRC COUNT: [drc count] ==="
save cla_gen_cmos_fixed
extract all
ext2spice cthresh 0
ext2spice
