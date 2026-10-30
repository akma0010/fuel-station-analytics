CREATE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_net_income_daily`
(
  sales_date DATE,
  Hari STRING,
  Bulan STRING,
  Suku_Tahun STRING,
  Tahun INT64,
  Total_Revenue_RM FLOAT64,
  Total_Cogs_RM FLOAT64,
  Total_Gross_Profit_RM FLOAT64,
  Total_Ops_Exp_RM FLOAT64,
  Net_Profit_RM FLOAT64
)
OPTIONS(
  expiration_timestamp=TIMESTAMP "2026-12-26T05:28:11.606Z"
);