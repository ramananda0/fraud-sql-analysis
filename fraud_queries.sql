
-- Q1. Overall fraud rate
-- Business question: how big is the fraud problem?
SELECT COUNT(*) AS total_txns,
       SUM(Class) AS fraud_txns,
       ROUND(100.0 * SUM(Class) / COUNT(*), 3) AS fraud_rate_pct
FROM transactions;


-- Q2. Amount profile: fraud vs normal
-- Business question: do fraudsters behave differently on amount?
SELECT Class,
       COUNT(*)  AS txns,
       ROUND(AVG(Amount), 2) AS avg_amount,
       ROUND(MIN(Amount), 2) AS min_amount,
       ROUND(MAX(Amount), 2) AS max_amount,
       ROUND(SUM(Amount), 2) AS total_amount
FROM transactions
GROUP BY Class;


-- Q3. Share of transaction count vs share of dollar value that is fraud
-- Business question: is fraud rarer by count than by money lost?
SELECT ROUND(100.0 * SUM(Class) / COUNT(*), 3) AS fraud_share_of_count_pct,
       ROUND(100.0 * SUM(CASE WHEN Class = 1 THEN Amount END) / SUM(Amount), 3) AS fraud_share_of_value_pct
FROM transactions;


-- Q4. Fraud rate by hour of day
-- Business question: when should monitoring be strongest?
SELECT CAST(Time / 3600 AS INTEGER) % 24 AS hour_of_day,
       COUNT(*) AS txns,
       SUM(Class) AS fraud_txns,
       ROUND(100.0 * SUM(Class) / COUNT(*), 3) AS fraud_rate_pct
FROM transactions
GROUP BY hour_of_day
ORDER BY fraud_rate_pct DESC;


-- Q5. Fraud rate by amount band (CASE)
-- Business question: which amount ranges deserve tighter rules?
SELECT CASE
         WHEN Amount < 10    THEN '1) under 10'
         WHEN Amount < 100   THEN '2) 10 - 99'
         WHEN Amount < 500   THEN '3) 100 - 499'
         WHEN Amount < 1000  THEN '4) 500 - 999'
         ELSE                     '5) 1000 and above'
       END AS amount_band,
       COUNT(*) AS txns,
       SUM(Class) AS fraud_txns,
       ROUND(100.0 * SUM(Class) / COUNT(*), 3) AS fraud_rate_pct
FROM transactions
GROUP BY amount_band
ORDER BY amount_band;


-- Q6. Ten largest fraud transactions
-- Business question: which single cases cost the most?
SELECT txn_id, Time, Amount
FROM transactions
WHERE Class = 1
ORDER BY Amount DESC
LIMIT 10;


-- Q7. Rank fraud transactions by amount within each hour (window function)
-- Business question: what is the biggest fraud case in every hour?
SELECT hour_of_day, txn_id, Amount, rank_in_hour
FROM (
  SELECT txn_id,
         Amount,
         CAST(Time / 3600 AS INTEGER) % 24 AS hour_of_day,
         RANK() OVER (
           PARTITION BY CAST(Time / 3600 AS INTEGER) % 24
           ORDER BY Amount DESC
         ) AS rank_in_hour
  FROM transactions
  WHERE Class = 1
)
WHERE rank_in_hour = 1
ORDER BY hour_of_day;


-- Q8. Transactions far above the average amount (CTE)
-- Business question: do unusually large transactions carry more fraud risk?
WITH stats AS (
  SELECT AVG(Amount) AS avg_amount FROM transactions
)
SELECT CASE WHEN t.Amount > 3 * s.avg_amount THEN 'above 3x average'
            ELSE 'normal range' END AS amount_group,
       COUNT(*) AS txns,
       SUM(t.Class)  AS fraud_txns,
       ROUND(100.0 * SUM(t.Class) / COUNT(*), 3) AS fraud_rate_pct
FROM transactions t
CROSS JOIN stats s
GROUP BY amount_group;


-- Q9. Cumulative fraud loss over time (running total)
-- Business question: how quickly does the loss build up through the day?
WITH hourly AS (
  SELECT CAST(Time / 3600 AS INTEGER) AS hour_since_start,
         SUM(CASE WHEN Class = 1 THEN Amount ELSE 0 END) AS fraud_amount
  FROM transactions
  GROUP BY hour_since_start
)
SELECT hour_since_start,
       ROUND(fraud_amount, 2) AS fraud_amount,
       ROUND(SUM(fraud_amount) OVER (ORDER BY hour_since_start), 2) AS cumulative_fraud_amount
FROM hourly
ORDER BY hour_since_start;


-- Q10. Hour-over-hour change in fraud count (LAG)
-- Business question: which hours show sudden spikes that an alert should catch?
WITH hourly AS (
  SELECT CAST(Time / 3600 AS INTEGER) AS hour_since_start,
         SUM(Class) AS fraud_txns
  FROM transactions
  GROUP BY hour_since_start
)
SELECT hour_since_start,
       fraud_txns,
       LAG(fraud_txns) OVER (ORDER BY hour_since_start) AS previous_hour,
       fraud_txns - LAG(fraud_txns) OVER (ORDER BY hour_since_start) AS change_vs_previous_hour
FROM hourly
ORDER BY change_vs_previous_hour DESC;


-- Q11. Possible duplicate transactions
-- Business question: are there repeated identical amounts within the same minute?
-- Note: the dataset has no card or customer ID, so this is a rough rule only.
SELECT CAST(Time / 60 AS INTEGER) AS minute_bucket,
       Amount,
       COUNT(*) AS repeats,
       SUM(Class) AS fraud_txns
FROM transactions
WHERE Amount > 0
GROUP BY minute_bucket, Amount
HAVING COUNT(*) >= 3
ORDER BY repeats DESC
LIMIT 20;


-- Q12. Review-queue sizing: if we alert on every transaction above X, what do we catch?
-- Business question: what threshold balances fraud caught vs transactions to review?
SELECT threshold,
       COUNT(*) AS alerts,
       SUM(Class) AS fraud_caught,
       ROUND(100.0 * SUM(Class) / COUNT(*), 2) AS precision_pct
FROM (
  SELECT 100 AS threshold, Class FROM transactions WHERE Amount >= 100
  UNION ALL
  SELECT 500, Class FROM transactions WHERE Amount >= 500
  UNION ALL
  SELECT 1000, Class FROM transactions WHERE Amount >= 1000
)
GROUP BY threshold
ORDER BY threshold;
