"""Generate synthetic finance source data for the finance-analytics-dbt project.

Outputs CSVs into ./data/raw/ :
  raw_securities.csv, raw_accounts.csv, raw_transactions.csv,
  raw_prices.csv, raw_fx_rates.csv

Design notes (for the README / interviews):
- Securities span asset classes and listing currencies (USD, EUR, GBP).
- Prices are daily business-day closes with random-walk returns; a few
  deliberate missing price days and one delisted security test downstream
  handling.
- Transactions are buys/sells that drive positions; positions themselves
  are derived in dbt (reconciliation test ties them back to transactions).
- FX rates are daily EUR-based rates for switchable reporting currency.
"""
import csv
import os
import random
from datetime import date, timedelta

random.seed(42)

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "data", "raw")
os.makedirs(OUT_DIR, exist_ok=True)

START = date(2025, 1, 2)
END = date(2026, 12, 11)

ASSET_CLASSES = ["Equity", "Bond", "ETF", "REIT"]
SECTORS = ["Technology", "Financials", "Healthcare", "Energy",
           "Consumer", "Industrials", "Utilities", "Materials"]
CURRENCIES = ["USD", "EUR", "GBP"]
COUNTRIES = {"USD": "US", "EUR": "DE", "GBP": "GB"}


def business_days(start, end):
    d = start
    while d <= end:
        if d.weekday() < 5:
            yield d
        d += timedelta(days=1)


DAYS = list(business_days(START, END))

# --- Securities -------------------------------------------------------------
securities = []
for i in range(1, 121):
    ccy = random.choices(CURRENCIES, weights=[0.55, 0.30, 0.15])[0]
    securities.append({
        "security_id": f"SEC{i:04d}",
        "ticker": f"TKR{i:03d}",
        "security_name": f"Synthetic {random.choice(SECTORS)} {i}",
        "asset_class": random.choice(ASSET_CLASSES),
        "sector": random.choice(SECTORS),
        "listing_currency": ccy,
        "country": COUNTRIES[ccy],
        "is_active": "true",
    })
# One delisted security: inactive from mid-2026
securities[7]["is_active"] = "false"

# --- Accounts ---------------------------------------------------------------
accounts = []
for i in range(1, 21):
    accounts.append({
        "account_id": f"ACC{i:03d}",
        "account_name": f"Portfolio {i}",
        "account_type": random.choice(["Pension", "Insurance", "Retail", "Institutional"]),
        "base_currency": random.choice(["EUR", "USD"]),
        "inception_date": (START - timedelta(days=random.randint(30, 700))).isoformat(),
    })

# --- Prices -----------------------------------------------------------------
prices = []
last_price = {}
for sec in securities:
    price = round(random.uniform(10, 400), 2)
    delist_date = date(2026, 6, 30) if sec["is_active"] == "false" else None
    for d in DAYS:
        if delist_date and d > delist_date:
            break
        price = max(0.5, price * (1 + random.gauss(0.0004, 0.012)))
        if random.random() < 0.004:  # deliberate missing price days
            continue
        prices.append({
            "security_id": sec["security_id"],
            "price_date": d.isoformat(),
            "close_price": round(price, 4),
            "currency": sec["listing_currency"],
        })
        last_price[(sec["security_id"], d)] = round(price, 4)

# --- FX rates (EUR base: units of currency per 1 EUR) -----------------------
fx_rates = []
fx = {"USD": 1.04, "GBP": 0.83}
for d in DAYS:
    for ccy in ["USD", "GBP"]:
        fx[ccy] = max(0.5, fx[ccy] * (1 + random.gauss(0, 0.003)))
        fx_rates.append({
            "rate_date": d.isoformat(),
            "from_currency": "EUR",
            "to_currency": ccy,
            "rate": round(fx[ccy], 6),
        })

# --- Transactions -----------------------------------------------------------
transactions = []
holdings = {}  # (account, security) -> quantity, to avoid selling short
txn_id = 1
for d in DAYS:
    for _ in range(random.randint(2, 6)):
        acc = random.choice(accounts)
        sec = random.choice(securities)
        if sec["is_active"] == "false" and d > date(2026, 6, 30):
            continue
        key = (acc["account_id"], sec["security_id"])
        held = holdings.get(key, 0)
        side = "BUY" if held == 0 or random.random() < 0.6 else "SELL"
        qty = random.randint(10, 500)
        if side == "SELL":
            qty = min(qty, held)
            if qty == 0:
                continue
        price = last_price.get((sec["security_id"], d), round(random.uniform(10, 400), 2))
        holdings[key] = held + qty if side == "BUY" else held - qty
        transactions.append({
            "transaction_id": f"TXN{txn_id:06d}",
            "account_id": acc["account_id"],
            "security_id": sec["security_id"],
            "trade_date": d.isoformat(),
            "settlement_date": (d + timedelta(days=2)).isoformat(),
            "side": side,
            "quantity": qty,
            "price": price,
            "currency": sec["listing_currency"],
            "commission": round(qty * price * 0.0005, 2),
        })
        txn_id += 1


def write_csv(name, rows):
    path = os.path.join(OUT_DIR, name)
    with open(path, "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)
    print(f"{name}: {len(rows):,} rows")


write_csv("raw_securities.csv", securities)
write_csv("raw_accounts.csv", accounts)
write_csv("raw_prices.csv", prices)
write_csv("raw_fx_rates.csv", fx_rates)
write_csv("raw_transactions.csv", transactions)
print("Done. CSVs in", os.path.abspath(OUT_DIR))
