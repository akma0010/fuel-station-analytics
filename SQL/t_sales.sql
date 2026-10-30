CREATE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_sales`
(
  SaleID STRING,
  DateID DATE,
  Hari STRING,
  Bulan INT64,
  Suku_Tahun INT64,
  Tahun INT64,
  PumpID STRING,
  ProductID STRING,
  Jenis_Minyak STRING,
  Meter_Open FLOAT64,
  Meter_Close FLOAT64,
  Liter_sold FLOAT64,
  Revenue_RM FLOAT64,
  Anomaly_Flag STRING,
  Pump_Efficiency_Index_Pct FLOAT64,
  Pump_Performance_Status STRING,
  Rolling_7D_Avg_Liter_Sold FLOAT64
)
OPTIONS(
  expiration_timestamp=TIMESTAMP "2026-11-30T12:38:13.823Z"
);