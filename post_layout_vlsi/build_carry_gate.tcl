# =====================================================================
# Part-II Q2: 8-Transistor Static CMOS Carry-Gating Cell
# Function: COUT = CIN & (~SIMD_MODE)
# Stage 1: Control INV (24L/12L) | Stage 2: NAND2 (24L/24L) | Stage 3: Buffer INV (40L/20L)
# All metal1 painted BEFORE contacts so zero contacts are overwritten
# =====================================================================

cellname rename (UNNAMED) carry_gate

# 1. N-Well (surrounds all PMOS and N-well ties by >= 6L)
box -4 50 98 117
paint nwell

# 2. Active Diffusion Regions (PMOS top, NMOS bottom)
# Stage 1 (Control INV): Wp=24, Wn=12
box 6 74 24 98; paint pdiffusion
box 6 14 24 26; paint ndiffusion
# Stage 2 (NAND2): Wp=24 (parallel), Wn=24 (series)
box 32 74 63 98; paint pdiffusion
box 32 14 63 38; paint ndiffusion
# Stage 3 (Output Buffer INV): Wp=40, Wn=20
box 71 58 89 98; paint pdiffusion
box 71 14 89 34; paint ndiffusion

# 3. Polysilicon Gates & Contact Landing Stubs (3L endcap past diffusion)
# Stage 1 gate (SIMD_MODE) + left stub
box 14 11 16 101; paint polysilicon
box 6  45 16 47;  paint polysilicon
# Stage 2 gates (Poly1=mbar, Poly2=CIN)
box 40 11 42 101; paint polysilicon
box 50 11 52 101; paint polysilicon
# Stage 3 gate (n_mid) + left stub
box 79 11 81 101; paint polysilicon
box 74 47 81 49;  paint polysilicon

# 4. All Metal1 Rails & Interconnects (Painted BEFORE contacts)
# Global VDD & GND rails
box 0 106 94 112; paint metal1
box 0 0   94 6;   paint metal1
# Stage 1 VDD/GND source straps & mbar drain bar
box 8  76 12 112; paint metal1
box 8  0  12 24;  paint metal1
box 18 16 22 96;  paint metal1
# Stage 2 VDD/GND source straps
box 34 76 38 112; paint metal1
box 57 76 61 112; paint metal1
box 34 0  38 36;  paint metal1
# Stage 3 VDD/GND source straps & COUT drain bar
box 73 60 77 112; paint metal1
box 73 0  77 32;  paint metal1
box 83 16 87 96;  paint metal1
# Signal routing: mbar (Stage1 drain -> Stage2 Poly1)
box 18 44 43 48;  paint metal1
# Signal routing: n_mid (Stage2 PMOS mid -> Stage2 NMOS right -> Stage3 gate)
box 44 62 48 96;  paint metal1
box 44 62 61 66;  paint metal1
box 57 16 61 66;  paint metal1
box 57 46 78 50;  paint metal1
# Input contact pads
box 6  44 10 48;  paint metal1
box 49 44 53 48;  paint metal1

# 5. All Contacts Painted LAST (Zero Overwrites Guaranteed)
# Well & substrate ties
box 4 107 90 111; paint nsubstratencontact
box 4 1   90 5;   paint psubstratepcontact
# Stage 1 contacts
box 8  76 12 96;  paint pdcontact
box 18 76 22 96;  paint pdcontact
box 8  16 12 24;  paint ndcontact
box 18 16 22 24;  paint ndcontact
box 6  44 10 48;  paint polycontact
# Stage 2 contacts
box 34 76 38 96;  paint pdcontact
box 44 76 48 96;  paint pdcontact
box 57 76 61 96;  paint pdcontact
box 34 16 38 36;  paint ndcontact
box 57 16 61 36;  paint ndcontact
box 39 44 43 48;  paint polycontact
box 49 44 53 48;  paint polycontact
# Stage 3 contacts
box 73 60 77 96;  paint pdcontact
box 83 60 87 96;  paint pdcontact
box 73 16 77 32;  paint ndcontact
box 83 16 87 32;  paint ndcontact
box 74 46 78 50;  paint polycontact

# 6. Pin Labels
box 8  107 12 111; label vdd c metal1
box 8  1   12 5;   label gnd c metal1
box 6  44  10 48;  label SIMD_MODE c metal1
box 49 44  53 48;  label CIN c metal1
box 83 46  87 50;  label COUT c metal1

save carry_gate
select top cell
box
extract all
ext2spice cthresh 0
ext2spice rthresh infinite
ext2spice hierarchy off
ext2spice
quit -noprompt
