"""Checks the tide maths on a made-up tide whose answers are known. Run: python locations/test_tides.py"""
import numpy as np

import tides as td

M2, S2, M4 = (2 * np.pi * td.SPEEDS[k] for k in ("M2", "S2", "M4"))
hours = td.sample_hours(480000, 28)
rng = np.random.default_rng(1)
P = 480000 - 300.0                                                        # a moment of high water
level = 2 * np.cos(M2 * (hours - P)) + .6 * np.cos(S2 * (hours - P))      # high water at P
lag = 1.5                                                                 # stream peaks 1.5h after high water
flow = np.cos(M2 * (hours - P - lag)) + .3 * np.cos(S2 * (hours - P - lag)) + .2 + rng.normal(0, .15, len(hours))   # with weather on top

z, u = td.Tide(hours, level), td.Tide(hours, flow)
hw, turn = td.highs(z, hours[0], hours[-1]), td.turns(u, hours[0], hours[-1])
assert 53 <= len(hw) <= 55, len(hw)
assert min(abs(hw - P)) < 2 / 60
# A quarter tide (3.1h) either side of the peak: turns at about HW-1.6h and HW+4.6h.
up, down = (td.after_high(turn[k], hw).mean() for k in (1, -1))
assert abs(up - (lag - td.M2_HOURS / 4)) < .1 and abs(down - (lag + td.M2_HOURS / 4)) < .1, (up, down)
# A double high (as at Weymouth or Southampton) counts once.
double = td.Tide(hours, np.cos(M2 * (hours - P)) - .5 * np.cos(M4 * (hours - P)))
assert 53 <= len(td.highs(double, hours[0], hours[-1])) <= 55
assert td.gaps(np.array([10.5]), np.array([10.0, 22.4]))[0] == 30
assert td.angle(350, 10) == 20 and round(td.bearing((51, 1), (51, 2))) == 90
print("tide maths: all checks passed")
