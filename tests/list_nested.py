grid = [
    [1, 2],
    [3, 4],
    [5, 6],
]

print(grid[0][1])
print(grid[2][0])

row_sums = []
for row in grid:
    row_sums.append(row[0] + row[1])

for s in row_sums:
    print(s)
