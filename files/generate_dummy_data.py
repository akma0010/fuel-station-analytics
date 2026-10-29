"""
Synthetic data generator for the Retail Fuel Analytics portfolio project.

All values are randomly generated (fixed seed, so results are reproducible).
No real station data is used. The tables mirror the BigQuery model:
Dim_Product, Dim_Date, Fact_Sale, Fact_Expenses, Fact_Invoice, Fact_Tanker.

Run:  python generate_dummy_data.py
Output: ./data_sample/*.csv
"""
import csv
import os
import random
from datetime import date, timedelta

random.seed(42)

OUT_DIR = "data_sample"
START, END = date(2025, 7, 6), date(2025, 10, 31)

# ---------------------------------------------------------------- products
PRODUCTS = [
    # ProductID, Jenis_Minyak, Price_Perliter (RM), Comission_Perliter (RM)
    ("PROD_PET01", "RON 95", 2.05, 0.15),
    ("PROD_DIE01", "BRONZE", 2.15, 0.10),
]
PRICE = {p[0]: p[2] for p in PRODUCTS}

# pump -> (product, average liters/day, meter rollover, starting meter)
PUMPS = {
    "PUMP_01": ("PROD_PET01", 600, 10000, None),
    "PUMP_02": ("PROD_PET01", 650, 10000, None),
    "PUMP_03": ("PROD_PET01", 2200, 10000, None),
    "PUMP_04": ("PROD_PET01", 1300, 10000, None),
    "PUMP_05": ("PROD_DIE01", 380, None, None),   # 6-digit diesel meter
    "PUMP_06": ("PROD_DIE01", 880, None, None),
}

# Demo events so the audit logic has something real to classify
METER_REPLACEMENT = {"PUMP_05": date(2025, 8, 18), "PUMP_06": date(2025, 8, 18)}
IDLE_DAYS = {("PUMP_05", date(2025, 9, 9))}

# Monsoon flood scenario: sales drop and tanker deliveries are delayed
FLOOD_START, FLOOD_END = date(2025, 10, 13), date(2025, 10, 15)
FLOOD_SALES_FACTOR = 0.5

# tank limits: (Overstock/capacity, Understock/reorder, Deadstock)
TANKS = {
    "PROD_PET01": (22000, 5000, 1000),
    "PROD_DIE01": (15000, 3000, 500),
}
OPENING_STOCK = {"PROD_PET01": 12000, "PROD_DIE01": 9000}
DELIVERY_SIZE = {"PROD_PET01": 10000, "PROD_DIE01": 5000}
ORDER_TRIGGER = {"PROD_PET01": 14000, "PROD_DIE01": 6000}  # place order below this stock


def daterange(a, b):
    d = a
    while d <= b:
        yield d
        d += timedelta(days=1)


def write_csv(name, header, rows):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")


# ---------------------------------------------------------------- Dim_Product / Dim_Date
write_csv(
    "Dim_Product.csv",
    ["ProductID", "Jenis_Minyak", "Price_Perliter", "Comission_Perliter"],
    PRODUCTS,
)

dim_date = []
for d in daterange(START, END):
    dim_date.append([d.isoformat(), d.strftime("%A"), d.strftime("%B"),
                     f"Q{(d.month - 1) // 3 + 1}", d.year])
write_csv("Dim_Date.csv", ["DateID", "Hari", "Bulan", "Suku_Tahun", "Tahun"], dim_date)

# ---------------------------------------------------------------- Fact_Sale
meter = {}
for pump, (prod, _, rollover, _) in PUMPS.items():
    meter[pump] = round(random.uniform(1000, 6000), 2) if rollover else float(random.randint(400000, 470000))

DOW_FACTOR = {0: 0.97, 1: 0.97, 2: 1.0, 3: 1.0, 4: 1.08, 5: 1.05, 6: 0.93}  # Mon..Sun

sales_rows = []
sales_by_day_prod = {}
n = 0
for d in daterange(START, END):
    for pump, (prod, avg, rollover, _) in PUMPS.items():
        n += 1
        open_m = meter[pump]
        if (pump, d) in IDLE_DAYS:
            liters = 0.0
        else:
            flood = FLOOD_SALES_FACTOR if FLOOD_START <= d <= FLOOD_END else 1.0
            liters = round(max(20, random.gauss(avg * DOW_FACTOR[d.weekday()] * flood, avg * 0.15)), 2)

        if METER_REPLACEMENT.get(pump) == d:
            # old meter swapped for a new unit: closing reading restarts near zero
            close_m = liters
        elif rollover:
            close_m = open_m + liters
            if close_m >= rollover:
                close_m -= rollover            # mechanical rollover
        else:
            close_m = open_m + liters
        close_m = round(close_m, 2)

        sales_rows.append([
            f"SALE_{n:06d}_{pump}", d.isoformat(), prod, pump,
            open_m, close_m, liters, round(liters * PRICE[prod], 4),
        ])
        meter[pump] = close_m
        sales_by_day_prod[(d, prod)] = sales_by_day_prod.get((d, prod), 0) + liters

write_csv(
    "Fact_Sale.csv",
    ["SaleID", "DateID", "ProductID", "PumpID", "Meter_Open", "Meter_Close",
     "Liter_sold", "Daily_Income"],
    sales_rows,
)

# ---------------------------------------------------------------- Fact_Invoice (restocks)
stock = dict(OPENING_STOCK)
invoice_rows = []
for prod, qty in OPENING_STOCK.items():          # opening stock entry on day 1
    invoice_rows.append([START.isoformat(), prod, float(qty)])

pending = {}  # prod -> delivery date
for d in daterange(START, END):
    for prod, (cap, reorder, dead) in TANKS.items():
        restock = 0.0
        if pending.get(prod) == d:
            restock = float(DELIVERY_SIZE[prod])
            invoice_rows.append([d.isoformat(), prod, restock])
            pending.pop(prod)
        stock[prod] += restock - sales_by_day_prod[(d, prod)]
        if stock[prod] < ORDER_TRIGGER[prod] and prod not in pending:
            arrival = d + timedelta(days=random.choice([1, 1, 2]))
            if FLOOD_START <= arrival <= FLOOD_END:      # road closed, tanker delayed
                arrival = FLOOD_END + timedelta(days=1)
            pending[prod] = arrival
write_csv("Fact_Invoice.csv", ["DateID", "ProductID", "Product_VolumeL"], invoice_rows)

# ---------------------------------------------------------------- Fact_Tanker (tank limits)
write_csv(
    "Fact_Tanker.csv",
    ["ProductID", "Overstock", "Understock", "Deadstock"],
    [[p, *TANKS[p]] for p in TANKS],
)

# ---------------------------------------------------------------- Fact_Expenses (cash basis)
exp_rows = []
e = 0
for d in daterange(START, END):
    items = []
    if d.day == 1:
        items += [("Salary", random.randint(4500, 5200))]
    if d.day == 5:
        items += [("Rent", 2500)]
    if d.day == 10:
        items += [("Electricity", round(random.uniform(380, 520), 2))]
    if d.day == 15:
        items += [("Salary", random.randint(2400, 2900))]
    if d.day == 20:
        items += [("Water", round(random.uniform(60, 110), 2))]
    if random.random() < 0.25:
        items += [("Maintenance", round(random.uniform(40, 350), 2))]
    for cat, amt in items:
        e += 1
        exp_rows.append([f"EXP_{e:05d}", d.isoformat(), cat, amt])
write_csv("Fact_Expenses.csv", ["ExpenseID", "DateID", "Category", "Amount"], exp_rows)

# ---------------------------------------------------------------- self-check
# liters must match meter math (incl. petrol rollover and meter replacement)
bad = 0
for _, _, _, pump, o, c, l, _ in sales_rows:
    rollover = PUMPS[pump][2]
    if c >= o:
        expected = c - o
    elif abs(l - c) < 0.01:
        expected = l                                  # meter replacement
    elif rollover:
        expected = rollover - o + c                   # rollover
    else:
        expected = None
    if expected is None or abs(expected - l) > 0.02:
        bad += 1
print(f"Self-check: {bad} meter mismatches (expected 0)")
