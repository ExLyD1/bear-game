#!/usr/bin/env python3
"""Bear Camp economy model. Prints when each upgrade is bought by an average player.
The numbers here are the source of the tables in SPEC.md section 8. Keep them in sync with Config.gd.
It is a rate model, not a physics simulation: the playtest bot has the final word."""
import json, math, sys

CAPACITY = [5, 8, 12, 18, 26, 36, 50]
DAMAGE = [1, 2, 3, 5, 8]
SPEED = [4.5, 5.2, 5.9, 6.6]
PRICE = [5, 8, 12, 18, 27, 40]
COOK_SECONDS = [1.2, 0.8, 0.5]
FIELDS = [dict(hp=3, meat=2, dist=13, count=6),
          dict(hp=8, meat=5, dist=21, count=6),
          dict(hp=60, meat=40, dist=30, count=1)]
SWING = 0.5
# (id, stat raised, cost)
PADS = [("cap_1", "cap", 19), ("spear_1", "dmg", 46), ("cap_2", "cap", 68), ("speed_1", "spd", 98),
        ("fire_2", "fires", 130), ("price_1", "price", 150), ("fence_1", "zone", 300), ("cap_3", "cap", 300),
        ("hauler_1", "haul", 430), ("hunter_1", "hunt", 460), ("spear_2", "dmg", 800), ("counter_2", "counters", 850),
        ("price_2", "price", 950), ("cook_1", "cook", 1400), ("cap_4", "cap", 1500), ("speed_2", "spd", 1800),
        ("cashier", "cash", 2000), ("hunter_2", "hunt", 2300), ("hauler_2", "haul", 2300), ("price_3", "price", 3500),
        ("fire_3", "fires", 5300), ("spear_3", "dmg", 5700), ("cap_5", "cap", 5800), ("fence_2", "zone", 6800),
        ("counter_3", "counters", 6300), ("cook_2", "cook", 7700), ("price_4", "price", 8200), ("speed_3", "spd", 12000),
        ("hunter_3", "hunt", 15000), ("hauler_3", "haul", 15000), ("cap_6", "cap", 19000), ("spear_4", "dmg", 20000),
        ("price_5", "price", 22000), ("lodge", None, 45000)]

def trip(s):
    best = None
    for z in range(s["zone"] + 1):
        f, cap = FIELDS[z], CAPACITY[s["cap"]]
        bears = math.ceil(cap / f["meat"])
        aoe = 1.6 if f["count"] > 1 else 1.0
        speed = SPEED[s["spd"]]
        kill = bears * math.ceil(f["hp"] / DAMAGE[s["dmg"]]) * SWING / aoe + bears * 1.92 * 4.5 / speed / aoe
        t = 2 * f["dist"] / speed + kill + cap * 0.06 + (0 if s["cash"] else 14 / speed) + 4
        r = cap / t if f["count"] > 1 else min(cap / t, 40 / 25)
        if best is None or r > best[0]:
            best = (r, t)
    return best

def income(s):
    rate, t = trip(s)
    f = FIELDS[min(s["zone"], 1)]
    hunters = 0.4 * DAMAGE[s["dmg"]] / SWING / f["hp"] * f["meat"] * 0.45 * s["hunt"]
    haulers = 0.45 * s["haul"] * (1 + 0.25 * s["spd"])
    limits = {"meat": rate + min(hunters, haulers), "fire": s["fires"] / COOK_SECONDS[s["cook"]],
              "customers": s["counters"] * 1.25}
    who = min(limits, key=limits.get)
    return limits[who] * PRICE[s["price"]], t, who

def main():
    s = dict(cap=0, dmg=0, spd=0, price=0, cook=0, fires=1, counters=1, hunt=0, haul=0, cash=0, zone=0)
    clock, rows = 0.0, []
    for pad, stat, cost in PADS:
        rate, t, who = income(s)
        clock += cost / rate
        rows.append(dict(pad=pad, cost=cost, minute=round(clock / 60, 1), wait_s=round(cost / rate),
                         income=round(rate, 1), trip_s=round(t), bottleneck=who))
        if stat:
            s[stat] += 1
    if "--tables" in sys.argv:
        print(json.dumps({
            "capacity": CAPACITY, "damage": DAMAGE, "speed": SPEED, "price": PRICE,
            "cook_seconds": COOK_SECONDS,
            "pads": [{"id": pad, "cost": cost} for pad, _stat, cost in PADS],
        })); return
    if "--json" in sys.argv:
        print(json.dumps(rows, indent=1)); return
    for r in rows:
        print("{pad:10}{cost:>7}  at {minute:>5} min  wait {wait_s:>4}s  ${income:>6}/s  trip {trip_s:>3}s  limited by {bottleneck}".format(**r))

main()
