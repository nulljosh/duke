#!/bin/sh
# From the title screen: a fresh farm in its own save (never load anyone else's). Coordinates are for 1920x1080 fullscreen.
cd "$(dirname "$0")"
i() { ./input "$@"; sleep 0.4; }
i click 590 965; sleep 2          # New
i click 1078 279; i text Duke     # Name
i click 1078 343; i text Duke     # Farm name
i click 1078 407; i text Games    # Favorite thing
i click 949 763                   # Skip intro
i click 1227 840                  # OK (standard farm is the default)
