-- Last-mile delivery SLA analysis (SQLite)
-- Source: clean_deliveries (1,000 orders cleaned in Excel)
-- SLA rule: On-Time if total delivery time <= 60 min

-- 1. Split raw flat table into two relational tables for JOIN queries
DROP TABLE IF EXISTS order_conditions;
DROP TABLE IF EXISTS delivery_orders;

CREATE TABLE order_conditions AS
SELECT
    Order_ID,
    Weather,
    Traffic_Level,
    Time_of_Day
FROM clean_deliveries;

-- Convert comma decimals (from Swedish Excel CSV export) to standard floats
CREATE TABLE delivery_orders AS
SELECT
    Order_ID,
    CAST(REPLACE(Distance_km, ',', '.') AS REAL) AS Distance_km,
    Vehicle_Type,
    Preparation_Time_min,
    Courier_Experience_yrs,
    Delivery_Time_min,
    Transit_Time_min,
    ROUND(CAST(REPLACE(Distance_km, ',', '.') AS REAL) / (Transit_Time_min / 60.0), 1) AS Avg_Speed_kmh,
    CASE
        WHEN Delivery_Time_min <= 60 THEN 'On-Time'
        ELSE 'Delayed'
    END AS SLA_Status
FROM clean_deliveries;


-- 2. Delay breakdown: merchant prep time vs. last-mile transit time
SELECT
    SLA_Status,
    COUNT(*) AS Order_Count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM delivery_orders), 1) AS Pct_Share,
    ROUND(AVG(Distance_km), 1) AS Avg_Distance_km,
    ROUND(AVG(Preparation_Time_min), 1) AS Avg_Prep_Min,
    ROUND(AVG(Transit_Time_min), 1) AS Avg_Transit_Min,
    ROUND(AVG(Delivery_Time_min), 1) AS Avg_Total_Min
FROM delivery_orders
GROUP BY SLA_Status;


-- 3. SLA rate and weighted speed by weather and vehicle type
-- Using total distance / total transit hours to avoid unweighted average bias
SELECT
    c.Weather,
    o.Vehicle_Type,
    COUNT(*) AS Order_Count,
    ROUND(AVG(o.Transit_Time_min), 1) AS Avg_Transit_Min,
    ROUND(SUM(o.Distance_km) / (SUM(o.Transit_Time_min) / 60.0), 1) AS Weighted_Speed_kmh,
    ROUND(SUM(CASE WHEN o.SLA_Status = 'On-Time' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS SLA_Rate_Pct
FROM delivery_orders o
JOIN order_conditions c ON o.Order_ID = c.Order_ID
WHERE c.Weather != 'Unknown'
GROUP BY c.Weather, o.Vehicle_Type
ORDER BY c.Weather, SLA_Rate_Pct DESC;


-- 4. Evening peak + high traffic SLA by courier experience tier
SELECT
    CASE
        WHEN o.Courier_Experience_yrs <= 1 THEN '1_Rookie (0-1 yr)'
        WHEN o.Courier_Experience_yrs <= 4 THEN '2_Mid (2-4 yrs)'
        ELSE '3_Senior (5+ yrs)'
    END AS Experience_Tier,
    COUNT(*) AS Peak_Orders,
    ROUND(AVG(o.Delivery_Time_min), 1) AS Avg_Total_Min,
    ROUND(SUM(CASE WHEN o.SLA_Status = 'On-Time' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS Peak_SLA_Pct
FROM delivery_orders o
JOIN order_conditions c ON o.Order_ID = c.Order_ID
WHERE c.Time_of_Day = 'Evening'
  AND c.Traffic_Level = 'High'
GROUP BY Experience_Tier
ORDER BY Experience_Tier;