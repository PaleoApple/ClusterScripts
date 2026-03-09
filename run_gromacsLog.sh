#!/bin/bash
# run_gromacs.sh

set -euo pipefail

# Get replica index from HTCondor
i=$1

# Input TPR (only change this in one place!)
tpr="production_nvt.tpr"

# Simulation prefix
prefix="run_${i}_prod"

# Make wrapper executable (if needed)
chmod +x gmx-gpu.sh

# === 5. Organize outputs ===
mkdir -p rawtrajs cleaned_trajs_andinfo state_files

# === 1. Run simulation ===
./gmx-gpu.sh mdrun -v -s "$tpr" -deffnm "$prefix"

# === 1b. Write sparse checkpoint trajectory with full solvent, jumps of 5000 frames===
echo 0 | ./gmx-gpu.sh trjconv -s "$tpr" -f "${prefix}.xtc" -o "${prefix}_sparse.xtc" -skip 5000

# === 2. Remove PBC and center ===
echo -e "1\n1" | ./gmx-gpu.sh trjconv -s "$tpr" -f "${prefix}.xtc" -o "${prefix}_nopbc.xtc" -pbc mol -center

# === 3. Remove solvent ===
echo 1 | ./gmx-gpu.sh trjconv -s "$tpr" -f "${prefix}_nopbc.xtc" -o "${prefix}_clean.xtc"

# === 4. Save cleaned structure (frame at time = 0 ps) ===
echo 1 | ./gmx-gpu.sh trjconv -s "$tpr" -f "${prefix}_nopbc.xtc" -o "${prefix}_clean.pdb" -dump 0

# Move raw trajectory sparse checkpoints
[ -f "${prefix}_sparse.xtc" ] && mv "${prefix}_sparse.xtc" rawtrajs/

# Clean raw and intermediate file
rm -f "${prefix}.xtc"
rm -f "${prefix}_nopbc.xtc"

# Move cleaned trajectory and associated outputs
[ -f "${prefix}_clean.xtc" ] && mv "${prefix}_clean.xtc" cleaned_trajs_andinfo/
[ -f "${prefix}_clean.pdb" ] && mv "${prefix}_clean.pdb" cleaned_trajs_andinfo/
[ -f "${prefix}.edr" ] && mv "${prefix}.edr" cleaned_trajs_andinfo/
[ -f "${prefix}.log" ] && mv "${prefix}.log" cleaned_trajs_andinfo/

# Move state files (input + output definitions)
[ -f "$tpr" ] && cp "$tpr" state_files/  # Copy, not move, to preserve original
[ -f "${prefix}.tpr" ] && mv "${prefix}.tpr" state_files/
[ -f "${prefix}.gro" ] && mv "${prefix}.gro" state_files/
[ -f "${prefix}.cpt" ] && mv "${prefix}.cpt" state_files/
