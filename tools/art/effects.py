"""Small sprites drawn around the cat: the heart and the sleep Zs."""
from pixels import grid, outlined

HEART = grid("""
.XX.XX.
XWRXRRX
XRRRRrX
.XRRrX.
..XrX..
...X...
""")

BIG_Z = outlined(grid("""
ZZZZz
...z.
..Z..
.Z...
ZZZZz
"""))

SMALL_Z = outlined(grid("""
ZZZz
..z.
.Z..
ZZZz
"""))
