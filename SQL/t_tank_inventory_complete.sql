CREATE OR REPLACE VIEW `cloudetlfuel-station-analytics.ETLPetroleumStation.t_tank_inventory_complete` AS
WITH all_invoices AS (
  -- 1. Ringkasan Restock Belian mengikut Tarikh & Produk (Invois)
  SELECT
    DateID,
    ProductID,
    SUM(Product_VolumeL) AS restock_today_liter
  FROM `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Invoice`
  GROUP BY DateID, ProductID
),

daily_sales AS (
  -- 2. Ringkasan Jualan Harian dari Fact_Sale
  SELECT
    DateID,
    ProductID,
    SUM(Liter_sold) AS sales_today_liter
  FROM `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Sale`
  GROUP BY DateID, ProductID
),

combined_daily_activity AS (
  -- 3. Gabungan Aktiviti Harian (Restock vs Sales)
  SELECT 
    s.DateID,
    s.ProductID,
    COALESCE(r.restock_today_liter, 0) AS restock_today_liter,
    COALESCE(s.sales_today_liter, 0) AS sales_today_liter
  FROM daily_sales s
  LEFT JOIN all_invoices r 
    ON s.DateID = r.DateID AND s.ProductID = r.ProductID
),

inventory_calculations AS (
  -- 4. Pengiraan Cumulative Running Balance & Purata Jualan 7 Hari
  SELECT
    c.DateID AS sales_date,
    p.ProductID,
    p.Jenis_Minyak,
    
    -- Had Threshold Tangki
    COALESCE(t.Overstock, 0) AS max_capacity_liter,
    COALESCE(t.Understock, 0) AS reorder_threshold_liter,
    COALESCE(t.Deadstock, 0) AS deadstock_limit_liter,

    -- Pergerakan Harian
    c.restock_today_liter,
    c.sales_today_liter,

    -- Baki Tangki Penutup Harian (Cumulative Balance - Tiada Baris NULL/Kosong)
    ROUND(
      SUM(c.restock_today_liter - c.sales_today_liter) OVER (
        PARTITION BY c.ProductID 
        ORDER BY c.DateID ASC
      ), 2
    ) AS closing_stock_today_liter,

    -- Purata Jualan 7 Hari Ke Belakang (Moving Average)
    ROUND(
      AVG(c.sales_today_liter) OVER (
        PARTITION BY c.ProductID 
        ORDER BY c.DateID ASC 
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
      ), 2
    ) AS avg_daily_sales_7d

  FROM combined_daily_activity c
  JOIN `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Product` p 
    ON c.ProductID = p.ProductID
  LEFT JOIN `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Tanker` t 
    ON p.ProductID = t.ProductID
)

-- 5. Output Utama
SELECT
  sales_date,
  ProductID,
  Jenis_Minyak,
  max_capacity_liter,
  reorder_threshold_liter,
  deadstock_limit_liter,
  restock_today_liter,
  sales_today_liter,
  closing_stock_today_liter,
  avg_daily_sales_7d,

  -----------------------------------------------------------------------
  -- NILAI NUMERIK UTAMA UNTUK CARD KPI POWER BI (DAYS REMAINING)
  -----------------------------------------------------------------------
  -- Nombor perpuluhan tepat (cth: 2.4 hari)
  ROUND(
    COALESCE(SAFE_DIVIDE(closing_stock_today_liter, NULLIF(avg_daily_sales_7d, 0)), 0), 
    1
  ) AS days_of_stock_remaining,

  -- Nombor genap (cth: 2 hari) - jika anda lebih suka angka tanpa perpuluhan dalam KPI Card
  CAST(
    FLOOR(COALESCE(SAFE_DIVIDE(closing_stock_today_liter, NULLIF(avg_daily_sales_7d, 0)), 0)) 
    AS INT64
  ) AS days_of_stock_remaining_integer,

  -----------------------------------------------------------------------
  -- LAJUR SOKONGAN UNTUK CONDITIONAL FORMATTING / ALERT
  -----------------------------------------------------------------------
  -- Status Code Ringkas untuk penentuan warna KPI Card (Merah / Hijau / Kuning)
  CASE 
    WHEN closing_stock_today_liter <= deadstock_limit_liter THEN 'CRITICAL'
    WHEN closing_stock_today_liter <= reorder_threshold_liter THEN 'REORDER'
    WHEN closing_stock_today_liter >= max_capacity_liter THEN 'OVERFLOW'
    ELSE 'NORMAL'
  END AS tank_status_code,

  -- Status Label berikon untuk Slicer / Table
  CASE 
    WHEN closing_stock_today_liter <= deadstock_limit_liter THEN '🛑 Critical'
    WHEN closing_stock_today_liter <= reorder_threshold_liter THEN '🔴 Reorder'
    WHEN closing_stock_today_liter >= max_capacity_liter THEN '🟡 Overflow'
    ELSE '🟢 Normal'
  END AS tank_status_label

FROM inventory_calculations
ORDER BY ProductID, sales_date ASC;
