# =====================================================================
# Part-I Q1.8: Clean Compact 4-Bit Registered CLA (286 MOSFETs)
# 9 Input DFFs -> PG (40T) -> CLA (76T) -> Sum (16T) -> 5 Output DFFs
# Deferred Non-Overlapping Vias + Full-Swing C_i on SUM Pass Gates
# =====================================================================

cellname rename (UNNAMED) full_cla_complete

# --- Deferred Via Queues (Painted LAST so wires never erase vias) ---
set Q_M2C {}
set Q_M3C {}
set Q_M4C {}

proc q_m2c {x y} { global Q_M2C; lappend Q_M2C [list $x $y] }
proc q_m3c {x y} { global Q_M3C; lappend Q_M3C [list $x $y] }
proc q_m4c {x y} { global Q_M4C; lappend Q_M4C [list $x $y] }

proc place_inst {cell inst x y} {
    box $x $y $x $y
    getcell $cell
    identify $inst
}

proc hwire {layer x1 x2 y {w 4}} {
    set hw [expr {$w/2}]
    if {$x1 > $x2} { set tmp $x1; set x1 $x2; set x2 $tmp }
    box [expr {$x1-$hw}] [expr {$y-$hw}] [expr {$x2+$hw}] [expr {$y+$hw}]
    paint $layer
}

proc vwire {layer x y1 y2 {w 4}} {
    set hw [expr {$w/2}]
    if {$y1 > $y2} { set tmp $y1; set y1 $y2; set y2 $tmp }
    box [expr {$x-$hw}] [expr {$y1-$hw}] [expr {$x+$hw}] [expr {$y2+$hw}]
    paint $layer
}

proc add_lbl {name layer x y} {
    box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]
    paint $layer
    label $name c $layer
}

# Connect M1 pin (xp,yp) -> M2 bridge -> M3 at (xm2,ym2) (no stacked vias)
proc pin1_to_m3 {xp yp xm2 ym2} {
    if {$xp == $xm2} {
        vwire metal2 $xp $yp $ym2 4
    } else {
        hwire metal2 $xp $xm2 $yp 4
    }
    q_m2c $xp $yp
    q_m3c $xm2 $ym2
}

# Connect M1 pin (xp,yp) -> M2 -> M3 at (xm2,ym2) -> M3 stub -> M4 at (xm4,ym2)
proc pin1_to_m4 {xp yp xm2 ym2 xm4} {
    pin1_to_m3 $xp $yp $xm2 $ym2
    hwire metal3 $xm2 $xm4 $ym2 4
    q_m4c $xm4 $ym2
}

# =====================================================================
# 1. PLACE ALL 17 SUBCELLS (COMPACT 5-ROW FLOORPLAN)
# =====================================================================

# Row 1 (Top): 9 Input TSPC DFFs (pitch = 160L, y = 1170..1268)
set in_names {A0 B0 A1 B1 A2 B2 A3 B3 C0}
for {set i 0} {$i < 9} {incr i} {
    set nm [lindex $in_names $i]
    set x0 [expr {40 + $i * 160}]
    place_inst d_ff_cmos "FF_IN_${nm}" $x0 1170
}

# Row 2: 4-Bit PG Generator (304 x 176, y = 900..1076)
place_inst pg_gen PG 560 900

# Row 3: 4-Bit CLA Carry Generator (696 x 332, y = 464..796)
place_inst cla_gen_cmos_fixed CLA 450 464

# Row 4: 4-Bit Sum Generator (126 x 168, y = 190..358)
place_inst sum_gen SUM 480 190

# Row 5 (Bottom): 5 Output TSPC DFFs (pitch = 160L, y = 20..118)
set out_names {S0 S1 S2 S3 C4}
for {set j 0} {$j < 5} {incr j} {
    set nm [lindex $out_names $j]
    set x0 [expr {240 + $j * 160}]
    place_inst d_ff_cmos "FF_OUT_${nm}" $x0 20
}

# =====================================================================
# 2. PRIMARY INPUT & OUTPUT LABELS
# =====================================================================
for {set i 0} {$i < 9} {incr i} {
    set nm [lindex $in_names $i]
    add_lbl "IN_${nm}" metal1 [expr {40 + $i * 160 + 5}] 1200
}
for {set j 0} {$j < 5} {incr j} {
    set nm [lindex $out_names $j]
    add_lbl "OUT_${nm}" metal1 [expr {240 + $j * 160 + 141}] 56
}

# =====================================================================
# 3. CHANNEL 1 (y = 1088..1158): Input DFF Q -> PG Inputs (A[3:0], B[3:0])
# =====================================================================
set ch1_nets {
    {0 45  79 -6  0 -10 1158 A0_reg}
    {1 3   23  0 -6   8 1148 B0_reg}
    {2 121 79 -6  0 -10 1138 A1_reg}
    {3 79  23  0 -6   8 1128 B1_reg}
    {4 197 79 -6  0 -10 1118 A2_reg}
    {5 155 23  0 -6   8 1108 B2_reg}
    {6 273 79 -6  0 -10 1098 A3_reg}
    {7 231 23  0 -6   8 1088 B3_reg}
}

foreach net $ch1_nets {
    lassign $net idx pg_lx pg_ly mdx mdy sdx ytrk lbl
    set xq    [expr {40 + $idx * 160 + 141}]
    set yq    1206
    set xq_m2 [expr {$xq + 6}]
    set xq_m4 [expr {$xq + 14}]

    set xp    [expr {560 + $pg_lx}]
    set yp    [expr {900 + $pg_ly}]
    set xp_m2 [expr {$xp + $mdx}]
    set yp_m2 [expr {$yp + $mdy}]
    set xp_m4 [expr {$xp_m2 + $sdx}]

    pin1_to_m4 $xq $yq $xq_m2 $yq $xq_m4
    pin1_to_m4 $xp $yp $xp_m2 $yp_m2 $xp_m4

    vwire metal4 $xq_m4 $yq $ytrk 4
    q_m4c $xq_m4 $ytrk
    hwire metal3 $xq_m4 $xp_m4 $ytrk 4
    add_lbl $lbl metal3 [expr {($xq_m4 + $xp_m4)/2}] $ytrk
    q_m4c $xp_m4 $ytrk
    vwire metal4 $xp_m4 $ytrk $yp_m2 4
}

# =====================================================================
# 4. CHANNEL 2 (y = 808..888) & LEFT BUS (x = 280..376): PG + C0 -> CLA
# =====================================================================
# C0_reg: FF_IN_C0 Q (1461, 1206) -> M4 at x=1475 -> Ch2 y=808 -> x=280 -> CLA C0 (455,560) & Ch3 (y=376)
pin1_to_m4 1461 1206 1467 1206 1475
vwire metal4 1475 1206 808 4
q_m4c 1475 808
hwire metal3 280 1475 808 4
add_lbl C0_reg metal3 900 808
q_m4c 280 808
vwire metal4 280 808 376 4
# Tap to CLA C0 (455, 560, already on M2)
q_m4c 280 560
hwire metal3 280 455 560 4
q_m3c 455 560

# PG outputs: {pg_lx pg_ly y_ch2 x_col y_cla y_ch3} (y_ch3=0 for G)
set ch2_nets {
    {51  26  818 292 568 416}
    {63  137 828 304 576 0}
    {127 26  838 316 584 426}
    {139 137 848 328 592 0}
    {203 26  858 340 600 436}
    {215 137 868 352 608 0}
    {279 26  878 364 616 446}
    {291 137 888 376 624 0}
}

foreach net $ch2_nets {
    lassign $net pg_lx pg_ly ych2 xcol ycla ych3
    set xp   [expr {560 + $pg_lx}]
    set yp   [expr {900 + $pg_ly}]
    set xm2  [expr {$xp + 6}]
    set xm4  [expr {$xp + 14}]

    pin1_to_m4 $xp $yp $xm2 $yp $xm4
    vwire metal4 $xm4 $yp $ych2 4
    q_m4c $xm4 $ych2
    hwire metal3 $xcol $xm4 $ych2 4
    q_m4c $xcol $ych2

    set ybot [expr {$ych3 > 0 ? $ych3 : $ycla}]
    vwire metal4 $xcol $ych2 $ybot 4

    # Tap into CLA left-edge M2 pin (x=455)
    q_m4c $xcol $ycla
    hwire metal3 $xcol 455 $ycla 4
    q_m3c 455 $ycla
}

# =====================================================================
# 5. CHANNEL 3 (y = 376..456): CLA (C1..C3) + C0_reg + P[3:0] -> SUM
#    Full-swing C[3:0] -> SUM/P[3:0] (pass gates)
#    PG/P[3:0]         -> SUM/C[3:0] (level-restoring inverter inputs)
# =====================================================================
# C0_reg (280,376) -> x=468 -> SUM P0 (528,269)
q_m4c 280 376
hwire metal3 280 468 376 4
q_m4c 468 376
vwire metal4 468 376 269 4
pin1_to_m4 528 269 522 269 468

# C1: CLA C1 (542,515) -> x=555 -> y=456 -> x=579 -> SUM P1 (590,269 via y=263)
pin1_to_m4 542 515 542 509 555
vwire metal4 555 509 456 4
q_m4c 555 456
hwire metal3 555 579 456 4
q_m4c 579 456
vwire metal4 579 456 263 4
pin1_to_m4 590 269 590 263 579

# C2: CLA C2 (682,515) -> x=672 -> Ch3 y=396 -> x=444 -> SUM P2 (528,279)
pin1_to_m4 682 515 682 509 672
vwire metal4 672 509 396 4
q_m4c 672 396
hwire metal3 444 672 396 4
q_m4c 444 396
vwire metal4 444 396 279 4
pin1_to_m4 528 279 522 279 444

# C3: CLA C3 (876,515) -> x=866 -> Ch3 y=406 -> x=632 -> SUM P3 (590,279 via y=285)
pin1_to_m4 876 515 876 509 866
vwire metal4 866 509 406 4
q_m4c 866 406
hwire metal3 632 866 406 4
q_m4c 632 406
vwire metal4 632 406 285 4
pin1_to_m4 590 279 590 285 632

# P0 (292,416) -> x=456 -> SUM C0 (483,213)
q_m4c 292 416
hwire metal3 292 456 416 4
q_m4c 456 416
vwire metal4 456 416 213 4
pin1_to_m4 483 213 477 213 456

# P1 (316,426) -> x=555 (y=426..207, 30L below C1) -> SUM C1 (545,213 via y=207)
q_m4c 316 426
hwire metal3 316 555 426 4
q_m4c 555 426
vwire metal4 555 426 207 4
pin1_to_m4 545 213 545 207 555

# P2 (340,436) -> x=432 -> SUM C2 (483,335)
q_m4c 340 436
hwire metal3 340 432 436 4
q_m4c 432 436
vwire metal4 432 436 335 4
pin1_to_m4 483 335 477 335 432

# P3 (364,446) -> x=567 -> SUM C3 (545,335 via y=341)
q_m4c 364 446
hwire metal3 364 567 446 4
q_m4c 567 446
vwire metal4 567 446 341 4
pin1_to_m4 545 335 545 341 567

# =====================================================================
# 6. CHANNEL 4 (y = 132..172): SUM (S0..S3) + CLA C4 -> Output DFFs
# =====================================================================
# S0_comb: SUM S0 (531,216) -> x=521 -> Ch4 y=132 -> FF_OUT_S0 D (245,50 via x=231)
pin1_to_m4 531 216 531 210 521
vwire metal4 521 210 132 4
q_m4c 521 132
hwire metal3 231 521 132 4
add_lbl S0_comb metal3 375 132
q_m4c 231 132
vwire metal4 231 132 50 4
pin1_to_m4 245 50 239 50 231

# S1_comb: SUM S1 (593,216) -> x=620 -> Ch4 y=142 -> FF_OUT_S1 D (405,50 via x=391)
pin1_to_m4 593 216 593 210 620
vwire metal4 620 210 142 4
q_m4c 620 142
hwire metal3 391 620 142 4
add_lbl S1_comb metal3 505 142
q_m4c 391 142
vwire metal4 391 142 50 4
pin1_to_m4 405 50 399 50 391

# S2_comb: SUM S2 (531,332) -> (521,338) -> (521,310) -> (418,310) -> Ch4 y=152 -> FF_OUT_S2 D (565,50 via x=551)
pin1_to_m4 531 332 531 338 521
vwire metal4 521 338 310 4
q_m4c 521 310
hwire metal3 418 521 310 4
q_m4c 418 310
vwire metal4 418 310 152 4
q_m4c 418 152
hwire metal3 418 551 152 4
add_lbl S2_comb metal3 485 152
q_m4c 551 152
vwire metal4 551 152 50 4
pin1_to_m4 565 50 559 50 551

# S3_comb: SUM S3 (593,332) -> x=648 -> Ch4 y=162 -> FF_OUT_S3 D (725,50 via x=711)
pin1_to_m4 593 332 593 338 648
vwire metal4 648 338 162 4
q_m4c 648 162
hwire metal3 648 711 162 4
add_lbl S3_comb metal3 680 162
q_m4c 711 162
vwire metal4 711 162 50 4
pin1_to_m4 725 50 719 50 711

# C4_comb: CLA C4 (1134,515) -> x=1124 -> Ch4 y=172 -> FF_OUT_C4 D (885,50 via x=871)
pin1_to_m4 1134 515 1134 509 1124
vwire metal4 1124 509 172 4
q_m4c 1124 172
hwire metal3 871 1124 172 4
add_lbl C4_comb metal3 1000 172
q_m4c 871 172
vwire metal4 871 172 50 4
pin1_to_m4 885 50 879 50 871

# =====================================================================
# 7. CLEAN POWER (VDD LEFT, GND RIGHT) & CLOCK (CLK LEFT) ON M3 / M4
# =====================================================================

# --- VDD: Left Vertical M4 Trunk (x=20) + Horizontal M3 Row Taps ---
vwire metal4 20 112 1262 6
add_lbl vdd metal4 20 700

# Row 1 VDD (9 Input DFFs)
hwire metal3 20 1332 1262 4
q_m4c 20 1262
for {set i 0} {$i < 9} {incr i} {
    set xv [expr {40 + $i * 160 + 6}]
    pin1_to_m3 $xv 1262 [expr {$xv + 6}] 1262
}
# Row 2 PG VDD (664, 971 -> M2 left to 658 -> M3 down to 965 -> left to 20)
pin1_to_m3 664 971 658 971
vwire metal3 658 971 965 4
hwire metal3 20 658 965 4
q_m4c 20 965
# Row 3 CLA VDD (474, 788 -> M2 left to 468 -> M3 left to 20)
pin1_to_m3 474 788 468 788
hwire metal3 20 468 788 4
q_m4c 20 788
# Row 4 SUM VDD (541, 261 -> M2 down to 255 -> M3 down to 245 -> left to 20)
pin1_to_m3 541 261 541 255
vwire metal3 541 255 245 4
hwire metal3 20 541 245 4
q_m4c 20 245
# Row 5 Output DFFs VDD (5 Output DFFs)
hwire metal3 20 892 112 4
q_m4c 20 112
for {set j 0} {$j < 5} {incr j} {
    set xv [expr {240 + $j * 160 + 6}]
    pin1_to_m3 $xv 112 [expr {$xv + 6}] 112
}

# --- GND: Right Vertical M4 Trunk (x=1496) + Horizontal M3 Row Taps ---
vwire metal4 1496 22 1172 6
add_lbl gnd metal4 1496 700

# Row 1 GND (9 Input DFFs)
hwire metal3 52 1496 1172 4
q_m4c 1496 1172
for {set i 0} {$i < 9} {incr i} {
    set xg [expr {40 + $i * 160 + 6}]
    pin1_to_m3 $xg 1172 [expr {$xg + 6}] 1172
}
# Row 2 PG GND (664, 902 -> M2 left to 658 -> M3 right to 1496)
pin1_to_m3 664 902 658 902
hwire metal3 658 1496 902 4
q_m4c 1496 902
# Row 3 CLA GND (474, 466 -> M2 left to 468 -> M3 right to 1496)
pin1_to_m3 474 466 468 466
hwire metal3 468 1496 466 4
q_m4c 1496 466
# Row 4 SUM GND (604, 268 -> M2 right to 610 -> M3 down to 245 -> right to 1496)
pin1_to_m3 604 268 610 268
vwire metal3 610 268 245 4
hwire metal3 610 1496 245 4
q_m4c 1496 245
# Row 5 Output DFFs GND (5 Output DFFs)
hwire metal3 252 1496 22 4
q_m4c 1496 22
for {set j 0} {$j < 5} {incr j} {
    set xg [expr {240 + $j * 160 + 6}]
    pin1_to_m3 $xg 22 [expr {$xg + 6}] 22
}

# --- CLK: Left Vertical M4 Spine (x=32) + Row 1 & Row 5 M3 Rails ---
vwire metal4 32 102 1252 4
add_lbl CLK metal4 32 700

hwire metal3 32 1326 1252 4
q_m4c 32 1252
for {set i 0} {$i < 9} {incr i} {
    q_m3c [expr {40 + $i * 160 + 6}] 1252
}

hwire metal3 32 886 102 4
q_m4c 32 102
for {set j 0} {$j < 5} {incr j} {
    q_m3c [expr {240 + $j * 160 + 6}] 102
}

# =====================================================================
# 8. PAINT ALL DEFERRED VIAS LAST (ZERO OVERWRITES GUARANTEED)
# =====================================================================
foreach pt $Q_M2C {
    lassign $pt x y
    box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]
    paint m2contact
}
foreach pt $Q_M3C {
    lassign $pt x y
    box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]
    paint m3contact
}
foreach pt $Q_M4C {
    lassign $pt x y
    box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]
    paint m4contact
}

# =====================================================================
# 9. SAVE, EXTRACT PARASITICS, AND PRINT BOUNDING BOX
# =====================================================================
save full_cla_complete
select top cell
box
extract all
ext2spice cthresh 0
ext2spice rthresh infinite
ext2spice hierarchy off
ext2spice
quit -noprompt
