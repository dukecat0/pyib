# A string-keyed dict exercised the way a parser uses one: every record's key
# is a *freshly built* string, so each lookup pays a content hash on a row
# whose cache is still cold. That is the case the string-hash loop in
# runtime/equal.c costs -- a dict probed with strings that already exist reads
# the cached answer instead (DESIGN.md#performance finding 16), and benchmarks that.
#
# Keys are ~30 bytes, past the point where a byte-at-a-time hash is a loop and
# not a tail. Both phases hash: phase 1 on insert, phase 2 because the rebuilt
# probe keys occupy new rows.
#
# Same intersection constraints as benchmark_dataset.py: no f-strings, no
# comprehensions, integer-only prints, and state derived from the loop index
# rather than an LCG so no multiplier lands past 2**53.

RECORDS = 1000000


def main():
    counts = {}
    index = 0
    while index < RECORDS:
        key = "sensor-" + str(index % 4096) + "-reading-" + str(index)
        counts[key] = index
        index = index + 1

    # Rebuilt keys, not the inserted ones: a fresh row has no cached hash, so
    # every probe hashes its content, the way a lookup by a parsed token does.
    total = 0
    index = 0
    while index < RECORDS:
        key = "sensor-" + str(index % 4096) + "-reading-" + str(index)
        total = (total + counts[key]) % 1000003
        index = index + 1

    print(len(counts), total)


main()
