CREATE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_sales_and_volume`
(
  sales_date DATE,
  Hari STRING,
  Bulan STRING,
  Suku_Tahun STRING,
  Tahun INT64,
  Kategori_Minyak STRING,
  Jenis_Minyak STRING,
  total_liter_sold FLOAT64,
  daily_income_by_product_rm FLOAT64,
  Total_Revenue_RM FLOAT64
)
OPTIONS(
  expiration_timestamp=TIMESTAMP "2026-11-29T13:26:44.718Z"
);