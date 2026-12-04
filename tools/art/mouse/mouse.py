"""The brown mouse, side on and facing right: a two-frame scurry, sitting up, and its head peeking out."""
from pixels import grid

RUN = [grid("""
.............XX.....
............XPPX....
.......XXXXXXPpX....
.....XXHHHHHHXXHX...
....XHHHHHHHHHHHkX..
p..XOHHHHHHHHHHHHPX.
.ppXOOOOOOOOHHCCCCX.
...XXMMMMMXXMXXXXX..
....XMMX....XMMX....
.....XX......XX.....
"""), grid("""
.............XX.....
............XPPX....
........XXXXXPpX....
......XXHHHHHXXHX...
.....XHHHHHHHHHHkX..
....XOHHHHHHHHHHPX..
..ppXOOOOOOOHHCCCCX.
.p..XXMMMMMMMMXXXX..
.....XXMMXMMXMMX....
......XXXX.XXXX.....
""")]
# Sitting up on its back legs, ears up, looking at the cat.
ALERT = grid("""
.......XX..XX.
......XPPXXPPX
......XPpXHpPX
.....XHHHHHHHX
.....XHHkHHkHX
....XOHHHHCPHX
....XOOHHCCX..
...XOOOOCCCCX.
..pXOOOOCCCCX.
.p.XMOOOCCCCX.
p..XMMMMMCCCX.
...XXMMXXMMXX.
....XXX..XXX..
""")
# The head alone, for peeking out of the hole.
PEEK = [row[11:] for row in RUN[0][:7]]
# Two eyes glinting in the dark of the hole, before the mouse comes out.
EYES = grid("""
W.W
""")
