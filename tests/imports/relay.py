"""Imports another module, to exercise a transitive import chain."""

from shapes import describe

RELAY_TAG = "relayed"


def relayed(kind):
    return RELAY_TAG + ": " + describe(kind)
