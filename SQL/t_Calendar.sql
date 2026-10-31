CREATE OR REPLACE TABLE `cloudetlfuel-station-analytics.ETLPetroleumStation.t_Calendar` AS
SELECT 
  DateID,
  Hari,
  -- Parse & Extract Nombor Hari (1 = Ahad, ..., 7 = Sabtu)
  EXTRACT(DAYOFWEEK FROM SAFE_CAST(DateID AS DATE)) AS Hari_Number,
  Bulan,
  -- Parse & Extract Nombor Bulan (1 = Jan, ..., 12 = Dis)
  EXTRACT(MONTH FROM SAFE_CAST(DateID AS DATE)) AS Bulan_Number,
  Suku_Tahun,
  Tahun
FROM `cloudetlfuel-station-analytics.ETLPetroleumStation.Dim_Date`
WHERE DateID IS NOT NULL 
  AND TRIM(CAST(DateID AS STRING)) != '';
