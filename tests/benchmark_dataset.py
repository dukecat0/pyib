# A large-dataset aggregation, the shape real ETL code has: build keys, group
# millions of records into a dict, then reduce and report.
#
# The other benchmarks here are microbenchmarks -- one operation in a tight loop
# -- and they are all short enough that a compiler's *startup* is a visible part
# of the measurement. Codon's runtime floor is ~17ms against pyib's ~0.3ms, so
# at 10-30ms per program that difference dominates and the timing says more
# about process startup than about compiled code. This one runs long enough for
# that to be noise, which is the only way the compute comparison is honest.
#
# Everything here is in the intersection of CPython, pyib and Codon, which is
# narrower than any one of them:
#
#   * no `sorted()`, `enumerate`, `zip` or dict comprehensions -- pyib has none
#     of them yet, so the sort is `list.sort()` and the loops are explicit;
#   * dict *iteration order* is not compared -- Codon's is not CPython's, so the
#     keys are collected and sorted before anything is printed;
#   * every printed number is an integer. A float's digits are a repr question
#     rather than a compute one, and the three do not agree on them;
#   * the pseudo-random values are derived from the loop index rather than from
#     an LCG. A textbook multiplier times a 31-bit state lands past 2**53, which
#     pyib traps on -- `benchmark_dict.py` records the same constraint.
#
# The work is deliberately mixed: string-keyed dict lookups (hashing by content
# on every probe, which is what a real group-by costs), integer accumulation,
# string construction and splitting, and a final sort.

# Sized so the run is ~1s rather than ~100ms. At 100ms Codon's ~17ms startup is
# 15% of its total and its run-to-run spread was +/-26ms, which is larger than
# any difference worth reporting; at ~1s the floor is under 2% and the spread
# closes. Scale is not decoration here, it is what makes the comparison mean
# anything.
RECORDS = 20000000
CATEGORIES = 64
PARSE_EVERY = 8


def build_names(count):
    names = []
    for index in range(count):
        names.append("cat" + str(index))
    return names


def aggregate(names, records):
    # Two parallel dicts rather than one dict of pairs: a value has to have one
    # type for Codon, and this keeps both maps `str -> int`.
    counts = {}
    totals = {}
    for index in range(CATEGORIES):
        counts[names[index]] = 0
        totals[names[index]] = 0

    checksum = 0
    for index in range(records):
        key = names[(index * 37) % CATEGORIES]
        value = (index * 17) % 1000
        counts[key] = counts[key] + 1
        totals[key] = totals[key] + value
        checksum = (checksum + value) % 1000003
    return counts, totals, checksum


def parse_records(names, count):
    # The string half: build a record, split it, measure it. This is what makes
    # the benchmark allocate rather than just count.
    seen = 0
    for index in range(count):
        record = names[(index * 13) % CATEGORIES] + ":" + str((index * 7) % 500)
        parts = record.split(":")
        seen = seen + len(parts[0]) + len(parts[1])
    return seen


def main():
    names = build_names(CATEGORIES)
    counts, totals, checksum = aggregate(names, RECORDS)
    seen = parse_records(names, RECORDS // PARSE_EVERY)

    # Dict iteration order differs between the three, so sort before reducing.
    keys = []
    for key in counts:
        keys.append(key)
    keys.sort()

    averages = 0
    best_total = 0
    best_name = ""
    for key in keys:
        averages = averages + totals[key] // counts[key]
        if totals[key] > best_total:
            best_total = totals[key]
            best_name = key

    print(len(keys), checksum, seen, averages, best_name, best_total)


main()
