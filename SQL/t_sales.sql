-- Pump-level analytics table (one row per pump per day).
-- Note: dashboard anomaly flags and pump status are computed in Power BI (DAX);
-- Anomaly_Flag and Pump_Performance_Status here are an earlier draft.
-- Revenue reporting uses liters x Dim_Product price (see t_net_income_daily).

CREATE OR REPLACE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_sales` AS

WITH base_sales AS (
  SELECT
    s.SaleID,
    s.DateID,
    FORMAT_DATE('%A', s.DateID) AS Hari,
    EXTRACT(MONTH FROM s.DateID) AS Bulan,
    EXTRACT(QUARTER FROM s.DateID) AS Suku_Tahun,
    EXTRACT(YEAR FROM s.DateID) AS Tahun,
    s.PumpID,
    s.ProductID,
    s.Meter_Open,
    s.Meter_Close,
    s.Liter_sold,
    s.Daily_Income AS Revenue_RM,
    p.Jenis_Minyak,
    p.Price_Perliter,
    p.Comission_Perliter
  FROM
    `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Sale` s
  INNER JOIN
    `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Product` p
    ON SAFE_CAST(s.ProductID AS STRING) = SAFE_CAST(p.ProductID AS STRING)
  WHERE
    s.SaleID IS NOT NULL
    AND s.DateID IS NOT NULL
),

pump_daily_avg AS (
  SELECT
    ProductID,
    Tahun,
    Bulan,
    AVG(Liter_sold) AS Avg_Liter_Per_Pump_Monthly
  FROM
    base_sales
  GROUP BY
    ProductID,
    Tahun,
    Bulan
)

SELECT
  b.SaleID,
  b.DateID,
  b.Hari,
  b.Bulan,
  b.Suku_Tahun,
  b.Tahun,
  b.PumpID,
  b.ProductID,
  b.Jenis_Minyak,
  b.Meter_Open,
  b.Meter_Close,
  ROUND(b.Liter_sold, 2) AS Liter_sold,
  ROUND(b.Revenue_RM, 2) AS Revenue_RM,

  -- A) ANOMALY DETECTION
  CASE
    WHEN b.Meter_Close < b.Meter_Open THEN 'Error: Negative Meter Reading'
    WHEN ABS(b.Liter_sold - (b.Meter_Close - b.Meter_Open)) > 0.01 THEN 'Error: Discrepancy in Meter Math'
    WHEN b.Liter_sold > 3000 THEN 'Warning: Abnormal Volume Spike'
    ELSE 'Normal'
  END AS Anomaly_Flag,

  -- B) PUMP UTILIZATION & ASSET EFFICIENCY INDEX
  ROUND((b.Liter_sold / NULLIF(pda.Avg_Liter_Per_Pump_Monthly, 0)) * 100, 2) AS Pump_Efficiency_Index_Pct,

  CASE
    WHEN (b.Liter_sold / NULLIF(pda.Avg_Liter_Per_Pump_Monthly, 0)) < 0.70 THEN 'Underperforming / Maintenance Check Needed'
    WHEN (b.Liter_sold / NULLIF(pda.Avg_Liter_Per_Pump_Monthly, 0)) > 1.30 THEN 'High Utilization'
    ELSE 'Optimal Utilization'
  END AS Pump_Performance_Status,

  -- C) SALES VELOCITY (7-Day Rolling Moving Average)
  ROUND(
    AVG(b.Liter_sold) OVER (
      PARTITION BY b.ProductID, b.PumpID
      ORDER BY b.DateID
      ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2
  ) AS Rolling_7D_Avg_Liter_Sold

FROM
  base_sales b
LEFT JOIN
  pump_daily_avg pda
    ON SAFE_CAST(b.ProductID AS STRING) = SAFE_CAST(pda.ProductID AS STRING)
   AND b.Tahun = pda.Tahun
   AND b.Bulan = pda.Bulan;
