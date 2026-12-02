# =====================================================================
# Part-II Q1: Build BOTH Baseline 8-Bit CLA (264T) & SIMD 8-Bit CLA (272T)
# Reuses exact verified pg_gen, cla_gen_cmos_fixed, sum_gen, and carry_gate
# =====================================================================

proc build_8bit {mode} {
    set topname [expr {$mode eq "simd" ? "cla_8bit_simd" : "cla_8bit_baseline"}]
    load (UNNAMED)
    cellname rename (UNNAMED) $topname

    set Q_M2C {}
    set Q_M3C {}
    set Q_M4C {}

    # Local helper lambdas via upvar
    proc q_m2c {x y} { upvar Q_M2C q; lappend q [list $x $y] }
    proc q_m3c {x y} { upvar Q_M3C q; lappend q [list $x $y] }
    proc q_m4c {x y} { upvar Q_M4C q; lappend q [list $x $y] }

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
    proc pin1_to_m3 {xp yp xm2 ym2} {
        upvar Q_M2C q2; upvar Q_M3C q3
        if {$xp == $xm2} { vwire metal2 $xp $yp $ym2 4 } else { hwire metal2 $xp $xm2 $yp 4 }
        lappend q2 [list $xp $yp]
        lappend q3 [list $xm2 $ym2]
    }
    proc pin1_to_m4 {xp yp xm2 ym2 xm4} {
        upvar Q_M2C q2; upvar Q_M3C q3; upvar Q_M4C q4
        if {$xp == $xm2} { vwire metal2 $xp $yp $ym2 4 } else { hwire metal2 $xp $xm2 $yp 4 }
        lappend q2 [list $xp $yp]
        lappend q3 [list $xm2 $ym2]
        hwire metal3 $xm2 $xm4 $ym2 4
        lappend q4 [list $xm4 $ym2]
    }

    # --- Build Both 4-Bit CLA Slices: Slice 0 (ox=0, bits 0..3) & Slice 1 (ox=1040, bits 4..7) ---
    foreach slice {{0 0} {1 1040}} {
        lassign $slice sidx ox
        set dx [expr {$ox - 220}]
        set b0 [expr {$sidx * 4}]

        # Place PG, CLA, SUM
        place_inst pg_gen             "PG${sidx}"  [expr {560 + $dx}] 900
        place_inst cla_gen_cmos_fixed "CLA${sidx}" [expr {450 + $dx}] 464
        place_inst sum_gen            "SUM${sidx}" [expr {480 + $dx}] 190

        # Primary Operand Input Labels (A[3:0]/B[3:0] or A[7:4]/B[7:4]) directly on PG M1 pins
        set pg_in_pins {
            {0 45  79 A} {0 3   23 B}
            {1 121 79 A} {1 79  23 B}
            {2 197 79 A} {2 155 23 B}
            {3 273 79 A} {3 231 23 B}
        }
        foreach pin $pg_in_pins {
            lassign $pin bi lx ly ab
            set bitnum [expr {$b0 + $bi}]
            add_lbl "${ab}${bitnum}" metal1 [expr {560 + $dx + $lx}] [expr {900 + $ly}]
        }

        # Primary Sum Output Labels (S[3:0] or S[7:4]) directly on SUM M1 pins
        set sum_out_pins {
            {0 51  26} {1 113 26} {2 51 142} {3 113 142}
        }
        foreach pin $sum_out_pins {
            lassign $pin bi lx ly
            set bitnum [expr {$b0 + $bi}]
            add_lbl "S${bitnum}" metal1 [expr {480 + $dx + $lx}] [expr {190 + $ly}]
        }

        # C0 vertical M4 trunk for this slice (x = 280 + dx, y = 376..560)
        vwire metal4 [expr {280 + $dx}] 376 560 4
        # Tap into CLA C0 (M2 pin at 455+dx, 560)
        q_m4c [expr {280 + $dx}] 560
        hwire metal3 [expr {280 + $dx}] [expr {455 + $dx}] 560 4
        q_m3c [expr {455 + $dx}] 560

        # PG outputs -> CLA left-edge M2 pins + P[3:0] down to Channel 3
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
            set xp   [expr {560 + $dx + $pg_lx}]
            set yp   [expr {900 + $pg_ly}]
            set xm2  [expr {$xp + 6}]
            set xm4  [expr {$xp + 14}]
            set xc   [expr {$xcol + $dx}]

            pin1_to_m4 $xp $yp $xm2 $yp $xm4
            vwire metal4 $xm4 $yp $ych2 4
            q_m4c $xm4 $ych2
            hwire metal3 $xc $xm4 $ych2 4
            q_m4c $xc $ych2

            set ybot [expr {$ych3 > 0 ? $ych3 : $ycla}]
            vwire metal4 $xc $ych2 $ybot 4

            q_m4c $xc $ycla
            hwire metal3 $xc [expr {455 + $dx}] $ycla 4
            q_m3c [expr {455 + $dx}] $ycla
        }

        # Channel 3: Full-swing C[3:0] -> SUM/P[3:0] (pass gates), PG/P[3:0] -> SUM/C[3:0] (inverters)
        # C0 -> SUM P0
        q_m4c [expr {280 + $dx}] 376
        hwire metal3 [expr {280 + $dx}] [expr {468 + $dx}] 376 4
        q_m4c [expr {468 + $dx}] 376
        vwire metal4 [expr {468 + $dx}] 376 269 4
        pin1_to_m4 [expr {528 + $dx}] 269 [expr {522 + $dx}] 269 [expr {468 + $dx}]

        # C1 -> SUM P1
        pin1_to_m4 [expr {542 + $dx}] 515 [expr {542 + $dx}] 509 [expr {555 + $dx}]
        vwire metal4 [expr {555 + $dx}] 509 456 4
        q_m4c [expr {555 + $dx}] 456
        hwire metal3 [expr {555 + $dx}] [expr {579 + $dx}] 456 4
        q_m4c [expr {579 + $dx}] 456
        vwire metal4 [expr {579 + $dx}] 456 263 4
        pin1_to_m4 [expr {590 + $dx}] 269 [expr {590 + $dx}] 263 [expr {579 + $dx}]

        # C2 -> SUM P2
        pin1_to_m4 [expr {682 + $dx}] 515 [expr {682 + $dx}] 509 [expr {672 + $dx}]
        vwire metal4 [expr {672 + $dx}] 509 396 4
        q_m4c [expr {672 + $dx}] 396
        hwire metal3 [expr {444 + $dx}] [expr {672 + $dx}] 396 4
        q_m4c [expr {444 + $dx}] 396
        vwire metal4 [expr {444 + $dx}] 396 279 4
        pin1_to_m4 [expr {528 + $dx}] 279 [expr {522 + $dx}] 279 [expr {444 + $dx}]

        # C3 -> SUM P3
        pin1_to_m4 [expr {876 + $dx}] 515 [expr {876 + $dx}] 509 [expr {866 + $dx}]
        vwire metal4 [expr {866 + $dx}] 509 406 4
        q_m4c [expr {866 + $dx}] 406
        hwire metal3 [expr {632 + $dx}] [expr {866 + $dx}] 406 4
        q_m4c [expr {632 + $dx}] 406
        vwire metal4 [expr {632 + $dx}] 406 285 4
        pin1_to_m4 [expr {590 + $dx}] 279 [expr {590 + $dx}] 285 [expr {632 + $dx}]

        # P0 -> SUM C0
        q_m4c [expr {292 + $dx}] 416
        hwire metal3 [expr {292 + $dx}] [expr {456 + $dx}] 416 4
        q_m4c [expr {456 + $dx}] 416
        vwire metal4 [expr {456 + $dx}] 416 213 4
        pin1_to_m4 [expr {483 + $dx}] 213 [expr {477 + $dx}] 213 [expr {456 + $dx}]

        # P1 -> SUM C1
        q_m4c [expr {316 + $dx}] 426
        hwire metal3 [expr {316 + $dx}] [expr {555 + $dx}] 426 4
        q_m4c [expr {555 + $dx}] 426
        vwire metal4 [expr {555 + $dx}] 426 207 4
        pin1_to_m4 [expr {545 + $dx}] 213 [expr {545 + $dx}] 207 [expr {555 + $dx}]

        # P2 -> SUM C2
        q_m4c [expr {340 + $dx}] 436
        hwire metal3 [expr {340 + $dx}] [expr {432 + $dx}] 436 4
        q_m4c [expr {432 + $dx}] 436
        vwire metal4 [expr {432 + $dx}] 436 335 4
        pin1_to_m4 [expr {483 + $dx}] 335 [expr {477 + $dx}] 335 [expr {432 + $dx}]

        # P3 -> SUM C3
        q_m4c [expr {364 + $dx}] 446
        hwire metal3 [expr {364 + $dx}] [expr {567 + $dx}] 446 4
        q_m4c [expr {567 + $dx}] 446
        vwire metal4 [expr {567 + $dx}] 446 341 4
        pin1_to_m4 [expr {545 + $dx}] 335 [expr {545 + $dx}] 341 [expr {567 + $dx}]

        # Subcell VDD taps to global horizontal M3 bars (y=965, y=788, y=245)
        pin1_to_m3 [expr {664 + $dx}] 971 [expr {658 + $dx}] 971
        vwire metal3 [expr {658 + $dx}] 971 965 4
        pin1_to_m3 [expr {474 + $dx}] 788 [expr {468 + $dx}] 788
        pin1_to_m3 [expr {541 + $dx}] 261 [expr {541 + $dx}] 255
        vwire metal3 [expr {541 + $dx}] 255 245 4

        # Subcell GND taps to global horizontal M3 bars (y=902, y=466, y=233)
        pin1_to_m3 [expr {664 + $dx}] 902 [expr {658 + $dx}] 902
        pin1_to_m3 [expr {474 + $dx}] 466 [expr {468 + $dx}] 466
        # SUM GND drops on M2 (x=610+dx) from y=268 -> y=233 to avoid crossing VDD M3 at y=245
        hwire metal2 [expr {604 + $dx}] [expr {610 + $dx}] 268 4
        vwire metal2 [expr {610 + $dx}] 268 233 4
        q_m2c [expr {604 + $dx}] 268
        q_m3c [expr {610 + $dx}] 233
    }

    # --- Primary Carry Input (CIN0) & Final Carry Output (C8) ---
    add_lbl CIN0 metal4 60 500
    add_lbl C8   metal1 1954 515

    # --- Inter-Block Carry Connection (CLA0/C4 -> CLA1/C0) ---
    if {$mode eq "baseline"} {
        # Direct metal connection from CLA0/C4 (914,515) to CLA1/C0 trunk (1100,509)
        pin1_to_m3 914 515 914 509
        hwire metal3 914 1100 509 4
        add_lbl C4_int metal3 1000 509
        q_m4c 1100 509
    } else {
        # Place 8T CMOS carry_gate in the corridor (960, 480)
        place_inst carry_gate CGATE 960 480
        add_lbl SIMD_MODE metal1 968 526

        # CLA0/C4 (914,515) -> CGATE/CIN (1011,526)
        pin1_to_m3 914 515 914 509
        hwire metal3 914 946 509 4
        add_lbl C4_int metal3 930 509
        vwire metal3 946 509 526 4
        hwire metal3 946 1005 526 4
        pin1_to_m3 1011 526 1005 526

        # CGATE/COUT (1045,528) -> CLA1/C0 trunk (1100,528)
        pin1_to_m3 1045 528 1051 528
        hwire metal3 1051 1100 528 4
        add_lbl CIN1 metal3 1075 528
        q_m4c 1100 528

        # CGATE VDD (970,589) -> M4 up to y=788 VDD bar
        pin1_to_m4 970 589 976 589 984
        vwire metal4 984 589 788 4
        q_m4c 984 788

        # CGATE GND (970,483) -> M2 down to y=466 GND bar
        hwire metal2 970 976 483 4
        vwire metal2 976 483 466 4
        q_m2c 970 483
        q_m3c 976 466
    }

    # --- Global VDD Trunk (Left, x=20) & Horizontal M3 Row Bars ---
    vwire metal4 20 245 965 6
    add_lbl vdd metal4 20 600
    hwire metal3 20 1478 965 4; q_m4c 20 965
    hwire metal3 20 1288 788 4; q_m4c 20 788
    hwire metal3 20 1361 245 4; q_m4c 20 245

    # --- Global GND Trunk (Right, x=1990) & Horizontal M3 Row Bars ---
    vwire metal4 1990 233 902 6
    add_lbl gnd metal4 1990 600
    hwire metal3 438 1990 902 4; q_m4c 1990 902
    hwire metal3 248 1990 466 4; q_m4c 1990 466
    hwire metal3 390 1990 233 4; q_m4c 1990 233

    # --- Paint All Deferred Vias LAST ---
    foreach pt $Q_M2C { lassign $pt x y; box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]; paint m2contact }
    foreach pt $Q_M3C { lassign $pt x y; box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]; paint m3contact }
    foreach pt $Q_M4C { lassign $pt x y; box [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}]; paint m4contact }

    save $topname
    select top cell
    box
    extract all
    ext2spice cthresh 0
    ext2spice rthresh infinite
    ext2spice hierarchy off
    ext2spice
}

build_8bit baseline
build_8bit simd
quit -noprompt
