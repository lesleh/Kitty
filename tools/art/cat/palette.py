"""The cat's colours: one letter per colour, as (red, green, blue, alpha). "." is transparent.

Fur shades lean yellow in the light and red in the shade, which reads warmer than plain darkening.
"""

COLOURS = {
    "X": (59, 31, 43, 255),  # outline
    "S": (122, 59, 46, 255),  # soft inner line, deepest fur shadow
    "M": (200, 98, 47, 255),  # fur shadow
    "T": (200, 98, 47, 255),  # tabby stripes
    "J": (104, 100, 124, 255),  # black cat: sheen
    "K": (70, 58, 60, 255),  # black cat: fur, a rusty black
    "L": (42, 37, 44, 255),  # black cat: shadow
    "U": (36, 31, 38, 255),  # black cat: ghost stripes
    "O": (238, 140, 58, 255),  # fur
    "H": (251, 182, 98, 255),  # fur highlight
    "h": (250, 196, 132, 255),  # pale ginger highlight
    "o": (241, 158, 84, 255),  # pale ginger
    "n": (209, 116, 54, 255),  # pale ginger shadow and stripes
    "A": (201, 164, 112, 255),  # brown tabby: fur highlight
    "B": (156, 115, 74, 255),  # brown tabby: fur
    "N": (112, 79, 54, 255),  # brown tabby: fur shadow
    "V": (84, 58, 44, 255),  # brown tabby: soft inner line
    "Y": (50, 34, 30, 255),  # brown tabby: stripes
    "a": (238, 222, 194, 255),  # brown tabby: buff muzzle, chest and paws
    "b": (208, 184, 150, 255),  # brown tabby: buff shadow
    "E": (118, 110, 128, 255),  # black fur highlight
    "D": (80, 74, 88, 255),  # black fur
    "F": (54, 49, 62, 255),  # black fur shadow
    "C": (255, 243, 226, 255),  # cream muzzle, chest and paws
    "c": (235, 205, 181, 255),  # cream shadow
    "P": (247, 161, 176, 255),  # pink ears and nose
    "p": (217, 102, 126, 255),  # pink shadow
    "m": (107, 46, 54, 255),  # mouth
    "G": (143, 209, 106, 255),  # iris: green, for the ginger
    "g": (78, 154, 74, 255),  # iris shadow
    "I": (238, 168, 54, 255),  # calico: amber iris
    "i": (178, 108, 34, 255),  # calico: amber iris shadow
    "Q": (242, 208, 70, 255),  # black cat: yellow-gold iris
    "q": (186, 146, 40, 255),  # black cat: yellow-gold iris shadow
    "e": (172, 168, 84, 255),  # brown tabby: hazel iris
    "f": (122, 110, 56, 255),  # brown tabby: hazel iris shadow
    "j": (252, 222, 206, 255),  # sphynx: skin highlight
    "s": (238, 190, 172, 255),  # sphynx: skin
    "d": (214, 154, 142, 255),  # sphynx: skin shadow
    "v": (166, 106, 106, 255),  # sphynx: soft inner line
    "u": (200, 138, 130, 255),  # sphynx: wrinkles
    "l": (255, 236, 226, 255),  # sphynx: pale muzzle and paws
    "t": (128, 214, 192, 255),  # sphynx: aqua iris
    "y": (62, 150, 140, 255),  # sphynx: aqua iris shadow
    "1": (196, 232, 140, 255),  # ginger: light at the bottom of the iris
    "2": (252, 216, 112, 255),  # calico: light at the bottom of the iris
    "4": (244, 150, 120, 255),  # blush
    "5": (176, 100, 84, 255),  # soft mouth line
    "~": (170, 215, 255, 255),  # tear
    "k": (26, 19, 38, 255),  # pupil
    "W": (255, 255, 255, 255),  # eye glint and claws
    "w": (255, 255, 255, 153),  # motion blur behind a swat
    "R": (240, 80, 106, 255),  # heart
    "r": (184, 50, 90, 255),  # heart shadow
    "Z": (157, 180, 240, 255),  # sleep Z
    "z": (94, 114, 196, 255),  # sleep Z shadow
    "_": (0, 0, 0, 56),  # ground shadow
}
