CREATE OR REPLACE VIEW `cloudetlfuel-station-analytics.ETLPetroleumStation.t_sales_and_volume` AS
SELECT
  s.DateID AS sales_date,
  d.Hari,
  d.Bulan,
  d.Suku_Tahun,
  d.Tahun,
  CASE 
    WHEN LOWER(p.Jenis_Minyak) LIKE '%diesel%' THEN 'Diesel'
    ELSE 'Petrol'
  END AS Kategori_Minyak,
  p.Jenis_Minyak,
  -- Dihadkan kepada 2 tempat perpuluhan
  ROUND(SUM(s.Liter_sold), 2) AS total_liter_sold,
  ROUND(SUM(s.Daily_Income), 2) AS daily_income_by_product_rm,
  ROUND(SUM(SUM(s.Daily_Income)) OVER (PARTITION BY s.DateID), 2) AS Total_Revenue_RM
FROM
  `cloudetlfuel-station-analytics.ETLPetroleumStation.Fact_Sale` s
LEFT JOIN
  `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Product` p ON s.ProductID = p.ProductID
LEFT JOIN
  `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Date` d ON s.DateID = d.DateID
GROUP BY
  sales_date, d.Hari, d.Bulan, d.Suku_Tahun, d.Tahun, p.Jenis_Minyak;
