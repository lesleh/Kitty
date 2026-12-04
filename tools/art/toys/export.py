"""Everything the build needs for the cat's toys: the ball of yarn's rolling frames."""
from toys import yarn

NAME = "toys"
IMAGE_PREFIX = "toy"
# The doc comment at the top of the Swift file.
SUMMARY = [
    "The toys' art. The images are in the asset catalog, under Toys; this file says which image is which.",
    "Each toy is a list of frames.",
]
SWIFT_TYPE = "ToyArt"
COLOURS = {
    "X": (59, 31, 43, 255),  # outline, the cat's own
    "L": (150, 196, 255, 255),  # yarn highlight
    "Y": (92, 142, 232, 255),  # yarn
    "D": (58, 94, 182, 255),  # yarn shadow
    "T": (40, 64, 140, 255),  # a wrap of thread
    "W": (226, 240, 255, 255),  # glint
}


# A line about each toy, for the Swift file.
DOCS = {"yarn": "The ball of yarn, a frame for each pixel it rolls. The frames loop."}


def animations():
    return {"yarn": yarn.frames()}
