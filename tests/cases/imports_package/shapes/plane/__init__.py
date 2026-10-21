from .square import side_length
from ..base import area_of

print("init shapes.plane")


def describe(side):
    return area_of(side) + side_length(area_of(side))
