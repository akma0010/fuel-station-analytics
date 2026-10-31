CREATE OR REPLACE VIEW `cloudetlfuel-station-analytics.ETLPetroleumStation.t_net_income_daily` AS
WITH daily_sales_summary AS (
  -- 1. Jualan Kasar & COGS berasaskan Liter Terjual
  SELECT
    s.DateID,
    -- Revenue means harga pasaran jualan end user
    SUM(s.Daily_Income) AS Total_Revenue_RM,
    -- COGS = Liter Terjual x Harga Kos Se-liter dibeli dari supplier
    SUM(s.Liter_sold * (p.Price_Perliter - p.Comission_Perliter)) AS Total_Cogs_RM,
    -- Gross profit
    SUM(s.Liter_sold * p.Comission_Perliter) AS Total_Gross_Profit_RM,
  FROM
    `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Sale` s
  LEFT JOIN
    `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Product` p ON s.ProductID = p.ProductID
  GROUP BY
    s.DateID
),
daily_expenses_summary AS (
  -- 2. Perbelanjaan Operasi Harian
  SELECT
    DateID,
    SUM(Amount) AS total_expenses_rm
  FROM
    `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Expenses`
  GROUP BY
    DateID
)

-- 3. Gabungan Laporan Untung Rugi Harian
SELECT
  s.DateID AS sales_date,
  d.Hari,
  d.Bulan,
  d.Suku_Tahun,
  d.Tahun,
  -- Gross Revenue (Duit Masuk Kaunter)
  ROUND(s.Total_Revenue_RM, 2) AS Total_Revenue_RM,
  -- Cost of Goods Sold (Kos Minyak Terjual)
  ROUND(s.Total_Cogs_RM, 2) AS Total_Cogs_RM,
  -- Gross Profit (Untung Kasar Minyak)
  ROUND(s.Total_Gross_Profit_RM, 2) AS Total_Gross_Profit_RM,
  -- Operating Expenses (Gaji/Bil Utility)
  ROUND(COALESCE(e.total_expenses_rm, 0), 2) AS Total_Ops_Exp_RM,
  -- Calculation Net Profit (Untung Bersih Sebenar)
  ROUND((s.Total_Gross_Profit_RM - COALESCE(e.total_expenses_rm, 0)), 2) AS Net_Profit_RM
FROM
  daily_sales_summary s
LEFT JOIN
  daily_expenses_summary e ON s.DateID = e.DateID
LEFT JOIN
  `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Date` d ON s.DateID = d.DateID;
