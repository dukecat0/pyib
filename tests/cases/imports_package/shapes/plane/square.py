print("init shapes.plane.square")


def side_length(area):
    # Integer square root by scan; keeps this to the supported subset.
    n = 0
    while n * n < area:
        n = n + 1
    return n
