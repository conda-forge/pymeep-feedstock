"""Check plugin discovery after conda relocates libmeep, even on CPU-only CI."""

import sys

import meep as mp

backend = sys.argv[1]
try:
    mp.Simulation(cell_size=mp.Vector3(1, 1), resolution=10, backend=backend).init_sim()
except RuntimeError as exc:
    # Missing hardware or the optional ROCm runtime is expected, not a missing plugin.
    if not ("no usable GPU" in str(exc) or "no GPU found" in str(exc)
            or (backend == "hip" and "libamdhip64.so.7:" in str(exc))):
        raise
