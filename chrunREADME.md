# Telco Customer Churn Analysis (Python, SQL Server, Power BI)

## Business question

Why are customers leaving, and which customers should the company try to keep?

## Data

- IBM Telco Customer Churn sample dataset, downloaded from Kaggle (uploaded by "blastchar").
- 7,043 customers, 21 columns. One row per customer.
- It describes a fictional telecom company, so the findings show the method, not a real business.

## Tools and what each was used for

| Tool | Used for |
|---|---|
| Python (pandas) | Cleaning the data and first exploration |
| SQL Server | Loading the data, then queries to find what drives churn |
| Power BI | A one-page dashboard with KPI cards, charts, a slicer and a recommendation |

## Steps

1. **Python:** loaded the CSV and found that `TotalCharges` was stored as text. Converted it to numbers. 11 rows were blank, all with tenure 0 (new customers not billed yet), so I filled them with 0 instead of dropping them. Created a `ChurnFlag` column (1 = left, 0 = stayed) and a `TenureGroup` column.
2. **SQL Server:** loaded the cleaned CSV into a table, then wrote queries using GROUP BY, CASE WHEN, a CTE and window functions. Cross-checked the results against Python.
3. **Power BI:** connected to SQL Server and built DAX measures (churn rate, churned customers, revenue lost, revenue at risk %). Checked every number against the SQL results.

## Key findings

- 26.5% of customers churned (1,869 of 7,043).
- Churned customers represent 30.5% of monthly revenue, which is higher than the churn rate because customers who left paid more than average (about $74 vs $65 per month).
- Month-to-month customers churn at 42.7%, versus 11.3% for one-year and 2.8% for two-year contracts. They account for about 87% of lost revenue.
- Customers in their first 12 months churn at 47.4%, falling to 9.5% after four years.
- Fiber optic customers churn at 41.9%, and fiber churns more than DSL within every contract type.
- Among fiber, month-to-month customers, those without tech support churn at 57.5%, versus 38.9% for those with it.

## Recommendation

Offer fiber month-to-month customers a contract upgrade bundled with tech support, and test the offer against a control group before rolling it out.

## Limitations

- The data shows links, not causes. For example, customers with tech support may simply be more engaged to begin with, which is why the offer should be tested.
- The dataset covers one quarter and has no dates, so trends over time cannot be analysed.
- It is a sample dataset for a fictional company.

## Files

- `telco_churn_analysis.py`: Python cleaning and exploration
- `telco_churn_clean.csv`: cleaned data
- `telco_churn_queries.sql`: SQL queries
- `telco_churn_dashboard.pbix`: Power BI dashboard
- `dashboard.png`: screenshot of the dashboard
