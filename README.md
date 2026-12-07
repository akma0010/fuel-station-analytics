# ⛽ Retail Fuel Station Operational Analytics Pipeline

## 1. Executive Summary & Business Impact

Operating a retail fuel station without an automated POS or BOS system means relying heavily on manual, handwritten daily records. In a high-frequency environment, this manual tracking leads to human errors, mismatched numbers, and operational blind spots. These issues cause endless headaches for the operations manager, frequently masking whether discrepancies stem from equipment failure, meter anomalies, or simple calculation mistakes.

To solve this, this project was built directly from on-site operational discussions to understand daily workflow friction and business requirements. Using a 4-month operational dataset spanning 6 pumps (4 Petrol, 2 Diesel), this pipeline bridges the gap between raw physical logs and automated business intelligence.

*(Note: Certain proprietary financial figures were sanitized or removed to protect business confidentiality).*

### Key Operational Challenges & Requirements Gathered:
- **Data Silos & Manual Tracking:** Daily fuel sales logs and delivery receipts were tracked separately on paper, leading to fragmented records and occasional omissions of delivered fuel volumes.
- **Lack of Inventory Visibility:** Operational decisions relied heavily on memory and manual estimates. Monitoring tank levels was difficult, heightening the risk of stock-outs, tank overflows, and delivery delays.
- **Tedious Reconciliation:** Cross-referencing fuel deliveries against daily sales required manual calculations. Discrepancies often took days to detect, sometimes only realized when a fuel tank ran completely dry.
- **Limited Pump-Level Tracking:** Handwritten flow-meter readings made it difficult to analyze pump utilization, track underperforming hardware, or handle meter edge cases (such as single-digit recording errors, flow-meter rollovers, or pump replacements).

---

## 2. Data Architecture & Pipeline Overview

The pipeline adopts a modern **Medallion Architecture (Bronze ➔ Silver ➔ Gold)** to transform raw, handwritten operational logs into reliable analytical models for business intelligence.

![Pipeline Architecture](screenshots/architecture.png)

*(Paper Logs ➔ Google Sheets ➔ Google BigQuery ➔ Power BI)*

### 1. Ingestion Layer (Raw Data Capture)
- Manual daily operational records are digitized into Google Sheets and synced to the central processing environment.
- Pre-ingestion validation ensures accurate transfer from paper logs, preventing cascading calculation errors caused by sequential data dependencies (e.g., previous day's closing meter matching current day's opening meter).

![Google Sheets Data Model](screenshots/google_sheets_model.png)

### 2. Storage & Warehousing Layer (Google BigQuery ELT)
Data imported from Google Sheets undergoes progressive transformation inside Google BigQuery:
- **Bronze Layer (Raw Staging):** Preserves immutable raw transactional records directly ingested from operational sheets.
- **Silver Layer (Cleaned & Standardized):** Applies edge-case processing to handle flow-meter rollovers, hardware replacement anomalies, and single-digit human recording errors.
- **Gold Layer (Analytics & Business Logic):** Computes core metrics including total sales, net margins/commissions, inventory status, and historical tank drawdown performance.

![BigQuery Data Model & Star Schema](screenshots/star_schema.png)

### 3. Serving & Analytics Layer (Power BI)
- Processed Gold tables feed directly into Power BI, driving DAX-computed KPIs and executive reporting models.
- Designed to provide the operations manager with complete operational status within **5 seconds** of viewing.
- Focuses on 3 primary analytical modules: **Sales Performance**, **Tanker/Inventory Management**, and **Pump Utilization**.

**Note on Synthetic Data & Core Stack:** This project is built end-to-end using **Google Sheets, Google BigQuery (SQL),** and **Power BI**—not a Python-centric application. Any Python script under the files/ folder was used solely to generate synthetic simulation data for demonstration and portfolio presentation while keeping actual operational figures sanitized.

---

## 3. Operational Mechanics & Handling Real-World Anomalies

In retail fuel distribution, flow meters on dispensing pumps periodically reset back to zero upon reaching their maximum capacity threshold. Without engineered edge-case handling, standard subtraction logic (`Closing Meter - Opening Meter`) produces severe negative volume calculations or corrupted metrics during rollover events.

To guarantee 100% data fidelity across sequential transactional dependencies, custom rollover recovery algorithms were built directly into the BigQuery SQL transformation layer.

### Flow Meter Capacity Thresholds:
- **Petrol Pumps (4 Units):** Flow meters roll over upon reaching **10,000 liters**.
- **Diesel Pumps (2 Units):** Flow meters roll over upon reaching **100,000 liters**.

### Rollover Mathematical Logic:
$$\text{Volume Sold} = \begin{cases} 
\text{Meter}_{\text{Close}} - \text{Meter}_{\text{Open}} & \text{if } \text{Meter}_{\text{Close}} \ge \text{Meter}_{\text{Open}} \\ 
(\text{Threshold} - \text{Meter}_{\text{Open}}) + \text{Meter}_{\text{Close}} & \text{if } \text{Meter}_{\text{Close}} < \text{Meter}_{\text{Open}} 
\end{cases}$$

### Handling Secondary Operational Anomalies:
1. **Single-Digit Recording Errors:** Validated daily meter progression against historical throughput caps. If a digit was omitted in paper logs (e.g., logging `450` instead of `4500`), automated flag checks alert and correct variance bounds.
2. **Hardware & Pump Replacements:** Logged meter replacement events with physical offset calibration tables so that a newly installed meter starting from zero does not trigger false rollover calculations.
3. **Fixed Margin & Commission Reconciliation:** Standardized commission logic at **RM0.10/liter for Petrol** and **RM0.15/liter for Diesel** across static retail price periods.
4. **Net Profit & Operational Scope:** Daily operational metrics cover 4 Petrol pumps (rollover threshold: 10,000 liters) and 2 Diesel pumps (rollover threshold: 100,000 liters) across a 4-month window, with net profit derived by accounting for daily operational expenses against fuel commissions.

---

## 4. Core Solution & Data Transformations (Handling Real-World Mess)

Building this pipeline wasn't just about connecting tools—it was about solving actual operational friction and cleaning up the messy realities of manual data entry. Here is how the data flows, how the schemas were structured, and how edge cases were handled:

### 1. End-to-End Tech Connector Flow
- **From Paper to Cloud (Ingestion):** Daily operational transactions and fuel delivery logs were digitized from manual paper sheets into Google Sheets. This served as our staging ground to ensure clean initial captures before centralizing the data.
- **Warehouse Transformation (BigQuery ELT):** Data was synced into Google BigQuery, where the core ETL/ELT transformations took place. BigQuery was chosen to handle the heavy lifting of joining multi-pump transactional tables and structuring clean data layers.
- **Serving Layer (Power BI):** The final modeled tables were fed directly into Power BI, delivering an executive-ready dashboard designed to give the operations manager a complete pulse of the station within 5 seconds.

### 2. Schema Adjustments & Data Cleaning
- **Fixing Human Inconsistencies:** Handled missing delivery receipts and manual typing errors from paper logs to prevent cascading calculation errors in daily running totals.
- **Custom Fiscal Calendar:** Configured the data models and weekly aggregates to strictly align with the premise's operational week starting on **Sunday**.
- **Static Commission Modeling:** Embedded fixed business pricing and commission tiers directly into the data structure—set at **RM0.10/liter for Petrol** and **RM0.15/liter for Diesel** across the recorded period.

### 3. The Core Engineering Highlight: Flow Meter Rollover Logic
In a physical gas station, mechanical/digital flow meters reset back to zero once they hit their maximum capacity threshold (just like a car odometer). Standard subtraction (`Meter Close - Meter Open`) would break completely during a rollover event, resulting in massive negative numbers or broken sales totals.

To fix this, custom conditional logic was engineered directly into the pipeline transformations based on the premise's exact hardware limits:
- **Petrol Pumps (4 Units, Limit: 10,000 Liters):** 
  If `Meter Close < Meter Open`, the volume sold is calculated as:
  $$\text{Volume Sold} = (10,000 - \text{Meter Open}) + \text{Meter Close}$$
- **Diesel Pumps (2 Units, Limit: 100,000 Liters):** 
  If `Meter Close < Meter Open`, the volume sold is calculated as:
  $$\text{Volume Sold} = (100,000 - \text{Meter Open}) + \text{Meter Close}$$

This ensures 100% data fidelity and accurate revenue/volume tracking, even when pumps reset mid-month.

---

## 5. Dashboard Insights & Key Performance Indicators (KPIs)

The Power BI dashboard was built with one primary goal in mind: giving the operations manager immediate, crystal-clear operational visibility within **5 seconds** of opening it, without needing to dig through messy spreadsheets.

The dashboard focuses on 3 main analytical modules:

1. **Sales & Throughput Performance:**
   - Tracks daily and weekly volume trends across all pumps.
   - Compares Petrol vs. Diesel sales performance mapped against our fixed commission rates (`RM0.10/L` and `RM0.15/L`), translating liters directly into business revenue.
2. **Inventory & Tanker Management:**
   - Monitors historical fuel stock levels and drawdown rates.
   - Helps mitigate operational risks like sudden stock-outs, delivery delays, or tank overflow hazards by tracking delivery logs against daily burn rates.
3. **Pump Utilization & Physical Anomaly Monitoring:**
   - Highlights which of the 6 pumps (4 Petrol, 2 Diesel) are handling the highest throughput.
   - Easily spots underperforming hardware or anomalies like unexpected meter jumps and recording gaps.
   - **Unaccounted Loss & Leakage Monitoring:** Helps the manager quickly flag physical operational anomalies—such as underground pipe leaks or dispenser meter drift—by comparing total pump throughput against physical tank levels to ensure low sales volumes don't mask hidden fuel loss.

![Sale Overview Dashboard](screenshots/01_sale.png)
![Tanker Performance Breakdown](screenshots/02_tanker.png)
![Pump Performance Breakdown](screenshots/03_pump.png)

## Tools
Google Sheets, BigQuery (SQL, CTEs), Power BI (DAX), Python (synthetic data)

## Author
Akma Aqishah | https://www.linkedin.com/in/akmaaqishahmukhtar/ | akmaaqishahmukhtar@gmail.com

© 2025 Akma Aqishah. All rights reserved.
