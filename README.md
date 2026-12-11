# last-mile-delivery-sla
# Last-Mile Delivery SLA Analysis

Operational analysis of 1,000 food delivery orders examining why deliveries miss a 60-minute SLA target, how weather and vehicle type interact, and how courier tenure holds up during peak congestion.

**Live interactive dashboard:** `https://maggiesaywhat.github.io/last-mile-delivery-sla/` *(enable GitHub Pages in repo settings to activate)*

![Last-Mile Delivery SLA Overview](assets/dashboard_overview.html.png)

## Project Scope & Tools

- **Data cleaning (Excel):** Standardized missing values (`Weather`, `Traffic_Level`, `Time_of_Day` filled as `Unknown`; missing `Courier_Experience_yrs` imputed with median) and derived `Transit_Time_min = Delivery_Time_min - Preparation_Time_min`.
- **Analysis (SQLite):** Split the flat CSV into two relational tables (`delivery_orders` and `order_conditions`), handled European comma-decimal formatting exported from Swedish Excel (`REPLACE` + `CAST`), and ran `JOIN`-based aggregations in [`sql/last_mile_sla_analysis.sql`](sql/last_mile_sla_analysis.sql).
- **Reporting (HTML/JS):** Built a Power BI-style interactive report (`index.html`) directly on top of all 1,000 order records so every filter and SLA threshold recalculates without approximation.

## Key Findings

1. **Delays come from road transit, not kitchen prep.**
   Overall on-time performance (<= 60 min) is **58.5%** (585 on-time, 415 delayed). Merchant preparation time differs by only **3.1 min** between on-time and delayed orders (15.7 min vs. 18.8 min), whereas transit time jumps by **33.1 min** (26.0 min vs. 59.1 min; transit-to-total correlation `r = 0.945`).

2. **Distance past 10 km is the main SLA cliff.**
   Orders under 5 km hit **96.4%** on-time and 5–10 km orders hit **87.5%**, but SLA drops to **43.3%** at 10–15 km and **9.2%** above 15 km. Orders >= 10 km account for **90.6%** of all delayed deliveries.

3. **Vehicle resilience shifts by weather.**
   Excluding 30 orders with `Unknown` weather (`n = 970`):
   - **Clear weather (64.5% SLA):** Scooters lead at **68.2%**.
   - **Rainy & Windy weather:** Cars hold up best (**68.2%** in rain, **70.0%** in wind), while Scooters drop to **48.4%** in rain and **47.8%** in wind.
   - **Snowy weather (40.2% SLA):** All vehicle types fall below 45%.

4. **Rookie couriers struggle sharply during evening high-traffic peaks.**
   Across the full dataset, senior couriers (5+ yrs) outperform rookies (0–1 yr) by **9.9 percentage points** (60.9% vs. 51.0%). Filtering to **Evening + High Traffic** (`n = 55`), that gap widens to **53.0 percentage points**:

   | Courier Experience | Peak Orders | Avg Delivery Time | Peak SLA (<= 60m) |
   | :--- | :---: | :---: | :---: |
   | 0–1 yr (Rookie) | 11 | 83.5 min | 9.1% |
   | 2–4 yrs (Mid) | 15 | 67.5 min | 40.0% |
   | 5+ yrs (Senior) | 29 | 55.9 min | 62.1% |

![Evening High Traffic Slice](assets/dashboard_peak_filter.png)

## Recommendations

- **Distance-based dispatch & realistic ETA:** Set dynamic ETA tiers beyond 10 km instead of a flat 60-minute promise, or cap two-wheeler radius during peak hours.
- **Weather-aware fleet routing:** Prioritize cars for longer routes in rainy and windy conditions where scooter SLA drops nearly 20 percentage points.
- **Peak-hour onboarding buffer:** Restrict rookie couriers (0–1 yr) from long-distance assignments during evening high-traffic windows until route familiarity improves.

## Methodological Notes & Limitations

- **Weighted speed:** Fleet average speed is calculated as `SUM(Distance_km) / (SUM(Transit_Time_min) / 60.0)` (**15.2 km/h** overall) rather than averaging per-order speeds, avoiding unweighted "average of averages" distortion.
- **Small subgroups:** Filtered slices such as Weather × Vehicle under Evening High Traffic contain cells with `n < 5` (flagged with `*` in the dashboard) and should be treated as directional rather than statistically conclusive.

## Repository Structure

```text
├── assets/
│   ├── dashboard_overview.jpg      # Full dataset view (n = 1,000)
│   └── dashboard_peak_filter.jpg   # Filtered view: Evening + High traffic (n = 55)
├── data/
│   └── clean_delivery_data.csv     # Cleaned dataset (semicolon-delimited)
├── sql/
│   └── last_mile_sla_analysis.sql  # SQLite table split & analytical queries
├── index.html                      # Interactive dashboard (GitHub Pages entry)
└── README.md
