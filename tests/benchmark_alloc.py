def main():
    # Allocation the shape a region reclaims and a collector has to trace: a
    # list built per iteration, read once, and dropped. Nothing survives the
    # loop body, so the ideal cost is a bump and a reset. What pyib does today
    # is allocate and keep, so this is also the benchmark that moves when
    # DESIGN.md#memory's Layer 0 lands.
    total = 0
    for i in range(400000):
        row = [i, i + 1, i + 2, i + 3]
        total = total + row[0] + row[3]
    print(total)


main()
