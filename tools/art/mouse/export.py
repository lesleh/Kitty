"""Everything the build needs for the mouse scene: the mouse and its hole."""
from mouse import hole, mouse

NAME = "mouse"
IMAGE_PREFIX = "mouse"
# The doc comment at the top of the Swift file.
SUMMARY = [
    "The mouse scene's art: the mouse and its hole. The images are in the asset catalog, under Mouse;",
    "this file says which image is which. Each is a list of frames.",
]
SWIFT_TYPE = "MouseArt"
COLOURS = {
    "X": (59, 31, 43, 255),  # outline, the cat's own
    "H": (218, 164, 112, 255),  # fur highlight
    "O": (170, 114, 74, 255),  # fur
    "M": (118, 78, 54, 255),  # fur shadow
    "C": (242, 222, 190, 255),  # belly and chin
    "P": (247, 161, 176, 255),  # pink ears and nose, the cat's own
    "p": (217, 102, 126, 255),  # pink shadow and tail
    "k": (26, 19, 38, 255),  # eye
    "W": (255, 255, 255, 255),  # eyes glinting in the dark
    "#": (30, 22, 36, 255),  # inside the hole
    "%": (110, 90, 104, 255),  # the hole's inner wall
}


# A line about each animation, for the Swift file.
DOCS = {
    "run": "The mouse scurrying right, 2 frames that loop.",
    "alert": "The mouse sitting up on its back legs, looking right.",
    "peek": "The mouse's head alone, facing right, drawn over the hole as it peeks out.",
    "eyes": "Two eyes glinting in the dark, drawn inside the hole before the mouse comes out.",
    "hole": "The hole opening, smallest first. Play it backwards to close it. Every frame is the same size.",
}


def animations():
    return {
        "run": mouse.RUN,
        "alert": [mouse.ALERT],
        "peek": [mouse.PEEK],
        "eyes": [mouse.EYES],
        "hole": hole.frames(),
    }
