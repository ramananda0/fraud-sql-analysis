# Credit Card Fraud Analysis in SQL

A SQL analysis of 284,807 credit card transactions to answer practical fraud-monitoring questions: how big is the problem, where does it concentrate, and what would an alert rule catch?

I wrote 12 queries in SQLite covering aggregation, `CASE`, CTEs, and window functions (`RANK`, `SUM() OVER`, `LAG`). Each query starts with a plain-language business question.

## Dataset

- **Source:** [Kaggle: Credit Card Fraud Detection](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud) (ULB Machine Learning Group). The CSV is not included in this repo because of its size.
- **Size:** 284,807 transactions over two days, 492 of them fraud (`Class = 1`).
- **Columns:** `Time` (seconds since the first transaction), `V1`-`V28` (anonymised features), `Amount`, `Class`.

## Files

| File | Purpose |
| --- | --- |
| `load_data.py` | Loads `creditcard.csv` into a SQLite database (`bank.db`) and adds a `txn_id` |
| `fraud_queries.sql` | The 12 documented queries |
| `screenshots/` | Query results (DB Browser for SQLite) |

## How to run

1. Download `creditcard.csv` from Kaggle and put it in this folder.
2. Install the requirement: `pip install pandas`
3. Run `python load_data.py` to create `bank.db`.
4. Open `bank.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) and run the queries from `fraud_queries.sql`.

## Queries and what they show

| # | Business question | SQL concepts |
| --- | --- | --- |
| 1 | How big is the fraud problem? | `COUNT`, `SUM`, `ROUND` |
| 2 | Do fraud transactions differ on amount? | `GROUP BY`, `AVG`, `MIN`, `MAX` |
| 3 | Is fraud rarer by count than by value? | Conditional aggregation (`CASE` inside `SUM`) |
| 4 | When should monitoring be strongest? | Derived column, `GROUP BY`, `ORDER BY` |
| 5 | Which amount ranges deserve tighter rules? | `CASE` bands |
| 6 | Which single fraud cases cost the most? | `ORDER BY`, `LIMIT` |
| 7 | What is the biggest fraud case in each hour? | `RANK() OVER (PARTITION BY ...)`, subquery |
| 8 | Do unusually large transactions carry more fraud risk? | CTE, `CROSS JOIN` |
| 9 | How does fraud loss build up over time? | CTE, running total with `SUM() OVER` |
| 10 | Which hours show sudden fraud spikes? | `LAG()` window function |
| 11 | Are there repeated identical amounts in the same minute? | `GROUP BY`, `HAVING` |
| 12 | What does an amount-based alert rule catch? | `UNION ALL`, precision calculation |

## Key findings

- **Fraud is very rare.** 492 of 284,807 transactions are fraud, a rate of 0.173% (Q1). Accuracy would be a misleading metric on data like this.
- **Fraud is slightly bigger in value than in count.** It makes up 0.173% of transactions but 0.239% of total dollar value (Q3). Average fraud amount is 122.21 versus 88.29 for normal transactions (Q2).
- **Fraud amounts are not extreme.** The largest fraud transaction is 2,125.87, while the largest normal transaction is 25,691.16 (Q2, Q6). Fraudsters here do not rely on very large amounts.
- **Large transactions carry about twice the risk.** Transactions above 3x the average amount have a 0.325% fraud rate, compared with 0.16% for the rest (Q8).
- **Fraud comes in bursts.** The biggest hour-over-hour jump is 41 extra fraud transactions (from 2 to 43 in hour 11 of the dataset). Hours 26, 7, and 2 also show jumps of 28, 20, and 19 (Q10).
- **Amount alone is a weak alert rule.** Alerting on transactions of 100 or more flags 57,385 transactions to catch 130 frauds (0.23% precision). At 500 or more, 9,492 alerts catch 35 frauds (0.37%) (Q12). A real system would need more signals than amount.
- **Repeated amounts are not a reliable fraud signal.** The most repeated amount in a single minute (5.00, 149 times) had no fraud at all (Q11).

## Screenshots

![Q1](screenshots/q1.png)
![Q2](screenshots/q2.png)
![Q3](screenshots/q3.png)
![Q4](screenshots/q4.png)
![Q5](screenshots/q5.png)
![Q6](screenshots/q6.png)
![Q7](screenshots/q7.png)
![Q8](screenshots/q8.png)
![Q9](screenshots/q9.png)
![Q10](screenshots/q10.png)
![Q11](screenshots/q11.png)
![Q12](screenshots/q12.png)

## Limitations

- `Time` is measured from the first transaction, not from midnight. "Hour of day" in Q4 and Q7 is therefore an approximation, not a true clock hour.
- The dataset has no customer or card ID, so I could not analyse behaviour per customer (for example, many transactions by one card in a short time). Q11 is only a rough rule.
- `V1`-`V28` are anonymised, so I could not interpret them in SQL. Modelling them is covered in my [fraud detection notebook](https://github.com/ramananda0/Credit_card_Fraud_Detection).
- These findings describe one dataset and are not a recommendation for a real bank's rules.

## Tools

SQLite, DB Browser for SQLite, Python (pandas) for loading data.

## Author

Ramananda Chakraborty | [GitHub](https://github.com/ramananda0) | ramananda.chakraborty0@gmail.com
