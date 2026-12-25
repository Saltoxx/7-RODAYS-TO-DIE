#!/bin/bash
# Bakes every remade model that is not in the first batch, a few per Blender start.
cd "$(dirname "$0")"
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
S="$RODAYS_ASSETS"                                       # the folder with the first, loose-part GLBs
L=$(ls $S/*.glb | xargs -n1 basename | sed 's/.glb//' | grep -v "Truck4x4\|Motorcycle\|AutoTurret\|Bicycle\|Minibike\|BladeTrap\|DartTrap\|ElectricFence\|LandClaim\|Bedroll")
echo $L | xargs -n 8 "$B" -b --factory-startup --python-exit-code 1 --python models/remake.py -- 2>&1 | grep --line-buffered "DONE\|Error\|  File"
