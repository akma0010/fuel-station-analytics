CREATE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_tank_inventory_complete`
(
  sales_date DATE,
  ProductID STRING,
  Jenis_Minyak STRING,
  max_capacity_liter INT64,
  reorder_threshold_liter INT64,
  deadstock_limit_liter INT64,
  restock_today_liter INT64,
  sales_today_liter FLOAT64,
  closing_stock_today_liter FLOAT64,
  avg_daily_sales_7d FLOAT64,
  days_of_stock_remaining FLOAT64,
  days_of_stock_remaining_integer INT64,
  tank_status_code STRING,
  tank_status_label STRING
)
OPTIONS(
  expiration_timestamp=TIMESTAMP "2026-11-29T13:26:51.145Z"
);