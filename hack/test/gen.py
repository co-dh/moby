import math, csv
with open("/tmp/data.csv", "w") as f:
    w = csv.writer(f)
    w.writerow(["x", "sin", "cos"])
    for i in range(40):
        x = i * 0.25
        w.writerow([round(x, 2), round(math.sin(x), 4), round(math.cos(x), 4)])
print("PyPy: wrote 40 rows to /tmp/data.csv")
