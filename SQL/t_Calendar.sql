CREATE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_Calendar`
(
  DateID DATE,
  Tarikh DATE,
  Hari STRING,
  Hari_Number INT64,
  Bulan STRING,
  Bulan_Number INT64,
  Suku_Tahun STRING,
  Tahun INT64,
  Week_Of_Month INT64,
  Week_Of_Month_Label STRING
)
OPTIONS(
  expiration_timestamp=TIMESTAMP "2026-12-15T04:42:49.713Z"
);