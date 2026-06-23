-- ============================================================
-- RFM Segmentation Pipeline — BigQuery Standard SQL
-- Author: Nupur Negi
-- Dataset: UCI Online Retail (loaded to BigQuery as `retail.transactions`)
-- ============================================================

-- Step 1: Clean raw transactions
-- Remove cancellations, missing customers, invalid prices/quantities
CREATE OR REPLACE TABLE retail.transactions_clean AS
SELECT
  InvoiceNo,
  StockCode,
  Description,
  Quantity,
  PARSE_TIMESTAMP('%d/%m/%Y %H:%M', InvoiceDate) AS InvoiceDate,
  UnitPrice,
  CustomerID,
  Country,
  SAFE_MULTIPLY(Quantity, UnitPrice) AS LineRevenue
FROM retail.transactions_raw
WHERE
  CustomerID IS NOT NULL
  AND NOT STARTS_WITH(InvoiceNo, 'C')        -- exclude cancellations
  AND Quantity > 0
  AND UnitPrice > 0
  AND NOT REGEXP_CONTAINS(StockCode, r'^[A-Z]+$')  -- exclude non-product codes
;

-- Step 2: Calculate RFM metrics per customer
-- Reference date = day after last transaction in dataset
CREATE OR REPLACE TABLE retail.rfm_base AS
WITH ref_date AS (
  SELECT DATE_ADD(MAX(DATE(InvoiceDate)), INTERVAL 1 DAY) AS snapshot_date
  FROM retail.transactions_clean
)
SELECT
  t.CustomerID,
  DATE_DIFF(r.snapshot_date, MAX(DATE(t.InvoiceDate)), DAY) AS Recency,
  COUNT(DISTINCT t.InvoiceNo)                                AS Frequency,
  ROUND(SUM(t.LineRevenue), 2)                               AS Monetary
FROM retail.transactions_clean t
CROSS JOIN ref_date r
GROUP BY t.CustomerID, r.snapshot_date
;

-- Step 3: Assign sextile scores (1=worst, 6=best) using NTILE
-- Recency is reversed: lower days = better = higher score
CREATE OR REPLACE TABLE retail.rfm_scored AS
SELECT
  CustomerID,
  Recency,
  Frequency,
  Monetary,
  -- Recency: reversed (lower recency days = better)
  7 - NTILE(6) OVER (ORDER BY Recency ASC)   AS R_Score,
  NTILE(6)     OVER (ORDER BY Frequency ASC) AS F_Score,
  NTILE(6)     OVER (ORDER BY Monetary ASC)  AS M_Score
FROM retail.rfm_base
;

-- Step 4: Composite score and segment labels
CREATE OR REPLACE TABLE retail.rfm_segments AS
SELECT
  CustomerID,
  Recency,
  Frequency,
  Monetary,
  R_Score,
  F_Score,
  M_Score,
  ROUND(R_Score * 0.4 + F_Score * 0.35 + M_Score * 0.25, 2) AS RFM_Score,
  CASE
    WHEN R_Score * 0.4 + F_Score * 0.35 + M_Score * 0.25 >= 5.0 THEN 'Champions'
    WHEN R_Score * 0.4 + F_Score * 0.35 + M_Score * 0.25 >= 4.0
         AND R_Score >= 4                                       THEN 'Loyal Customers'
    WHEN R_Score * 0.4 + F_Score * 0.35 + M_Score * 0.25 >= 3.5
         AND R_Score >= 3                                       THEN 'Potential Loyalists'
    WHEN R_Score <= 2 AND F_Score >= 4                         THEN 'At Risk'
    WHEN R_Score <= 2 AND F_Score <= 2                         THEN 'Lost'
    WHEN R_Score >= 4 AND F_Score <= 2                         THEN 'Recent Customers'
    ELSE 'Needs Attention'
  END AS Segment
FROM retail.rfm_scored
;

-- Step 5: Segment summary for reporting
SELECT
  Segment,
  COUNT(*)                      AS Customer_Count,
  ROUND(AVG(Recency), 1)        AS Avg_Recency_Days,
  ROUND(AVG(Frequency), 1)      AS Avg_Orders,
  ROUND(AVG(Monetary), 2)       AS Avg_Spend_GBP,
  ROUND(SUM(Monetary), 2)       AS Total_Revenue_GBP,
  ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(), 1) AS Pct_of_Customers
FROM retail.rfm_segments
GROUP BY Segment
ORDER BY Avg_Spend_GBP DESC
;
