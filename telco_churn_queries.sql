USE TelcoDB;
SELECT COUNT(*) AS total_customers FROM telco_raw;      -- expect 7043

/* ============================================================
   Telco Customer Churn - SQL Server queries
   Table: telco_raw (database: TelcoDB)
   Run each query on its own (select it, then press Execute).
   ============================================================ */
USE TelcoDB;
GO

/* ---------- PART 1: CHECK THE DATA LOADED CORRECTLY ---------- */

-- 1.1 Row count and unique customers (both should be 7043)
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT customerID)  AS unique_customers
FROM telco_raw;

-- 1.2 Churned customers (about 1,869) and churn rate (about 26.5%)
SELECT SUM(ChurnFlag) AS churned,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_pct
FROM telco_raw;

-- 1.3 Any empty values in the key columns? (all should be 0)
SELECT SUM(CASE WHEN customerID     IS NULL THEN 1 ELSE 0 END) AS null_id,
       SUM(CASE WHEN Contract       IS NULL THEN 1 ELSE 0 END) AS null_contract,
       SUM(CASE WHEN MonthlyCharges IS NULL THEN 1 ELSE 0 END) AS null_monthly,
       SUM(CASE WHEN TotalCharges   IS NULL THEN 1 ELSE 0 END) AS null_total,
       SUM(CASE WHEN Churn          IS NULL THEN 1 ELSE 0 END) AS null_churn
FROM telco_raw;

-- 1.4 The three groups in OnlineSecurity (No, Yes, No internet service)
SELECT OnlineSecurity, COUNT(*) AS customers
FROM telco_raw
GROUP BY OnlineSecurity;


/* ---------- PART 2: HEADLINE KPIs ---------- */

-- 2.1 One row with the numbers a manager asks for first
SELECT COUNT(*) AS total_customers,
       SUM(ChurnFlag) AS churned_customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct,
       ROUND(SUM(MonthlyCharges), 0) AS total_monthly_revenue,
       ROUND(SUM(CASE WHEN ChurnFlag = 1
                      THEN MonthlyCharges ELSE 0 END), 0)   AS monthly_revenue_lost,
       ROUND(SUM(CASE WHEN ChurnFlag = 1 THEN MonthlyCharges ELSE 0 END)
             * 100.0 / SUM(MonthlyCharges), 1)              AS revenue_at_risk_pct
FROM telco_raw;


/* ---------- PART 3: WHO IS LEAVING? ---------- */

-- 3.1 Churn by contract type
-- Python check: Month-to-month 0.427, One year 0.113, Two year 0.028
SELECT Contract,
       COUNT(*)                                          AS customers,
       SUM(ChurnFlag)                                    AS churned,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1)     AS churn_rate_pct
FROM telco_raw
GROUP BY Contract
ORDER BY churn_rate_pct DESC;

-- 3.2 Churn by tenure group (sorted from newest to oldest customers)
-- Python check: 0-12 0.474, 13-24 0.287, 25-48 0.204, 49-72 0.095
SELECT TenureGroup,
       COUNT(*)  AS customers,
       SUM(ChurnFlag) AS churned,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY TenureGroup
ORDER BY MIN(tenure);

-- 3.3 Churn by internet service
SELECT InternetService,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY InternetService
ORDER BY churn_rate_pct DESC;

-- 3.4 Churn by payment method
SELECT PaymentMethod,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY PaymentMethod
ORDER BY churn_rate_pct DESC;

-- 3.5 Contract AND tenure group together
SELECT Contract,
       TenureGroup,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY Contract, TenureGroup
ORDER BY churn_rate_pct DESC;


/* ---------- PART 4: HOW MUCH DOES IT MATTER? ---------- */

-- 4.1 Revenue lost by contract type, and each contract's share of all lost revenue
-- (SUM(...) OVER () is a window function: it adds up across all the rows)
SELECT Contract,
       ROUND(SUM(CASE WHEN ChurnFlag = 1 THEN MonthlyCharges ELSE 0 END), 0) AS monthly_revenue_lost,
       ROUND(SUM(CASE WHEN ChurnFlag = 1 THEN MonthlyCharges ELSE 0 END) * 100.0
             / SUM(SUM(CASE WHEN ChurnFlag = 1 THEN MonthlyCharges ELSE 0 END)) OVER (), 1)
                                                                             AS share_of_lost_revenue_pct
FROM telco_raw
GROUP BY Contract
ORDER BY monthly_revenue_lost DESC;

-- 4.2 Rank payment methods by churn rate (RANK is another window function)
SELECT PaymentMethod,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct,
       RANK() OVER (ORDER BY AVG(CAST(ChurnFlag AS float)) DESC) AS churn_rank
FROM telco_raw
GROUP BY PaymentMethod;

-- 4.3 Your "target group" using a CTE (a named temporary result)
-- New customers (first 12 months) on month-to-month contracts
WITH target_group AS (
    SELECT *
    FROM telco_raw
    WHERE Contract = 'Month-to-month'
      AND tenure <= 12
)
SELECT COUNT(*) AS customers_in_group,
       SUM(ChurnFlag)  AS churned,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct,
       ROUND(SUM(MonthlyCharges), 0) AS monthly_revenue,
       ROUND(SUM(CASE WHEN ChurnFlag = 0
                      THEN MonthlyCharges ELSE 0 END), 0) AS revenue_still_active
FROM target_group;       

/* ---------- PART 5: FOLLOW-UP QUESTIONS (added during the analysis) ---------- */

-- 5.1 Do higher-paying customers churn more? (internet service vs charge vs churn)
-- Result: Fiber optic 91.5 avg charge / 41.9% churn, DSL 58.1 / 19.0%, No internet 21.1 / 7.4%
SELECT InternetService,
       COUNT(*) AS customers,
       ROUND(AVG(MonthlyCharges), 1) AS avg_monthly_charge,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY InternetService
ORDER BY avg_monthly_charge DESC;

-- 5.2 Is it just the contract mix? Compare fiber and DSL within the same contract type
-- Result: Fiber month-to-month 54.6%, DSL month-to-month 32.2% (fiber is higher in every contract)
SELECT InternetService,
       Contract,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY InternetService, Contract
ORDER BY InternetService, churn_rate_pct DESC;

-- 5.3 Inside the highest-risk group (fiber + month-to-month): tech support vs churn
-- Result: No tech support 57.5% (1,796 customers), with tech support 38.9% (332 customers)
SELECT TechSupport,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
WHERE InternetService = 'Fiber optic'
  AND Contract = 'Month-to-month'
GROUP BY TechSupport
ORDER BY churn_rate_pct DESC;




/*SELECT InternetService,
       COUNT(*) AS customers,
       ROUND(AVG(MonthlyCharges), 1) AS avg_monthly_charge,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY InternetService
ORDER BY avg_monthly_charge DESC;



SELECT InternetService,
       Contract,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(ChurnFlag AS float)) * 100, 1) AS churn_rate_pct
FROM telco_raw
GROUP BY InternetService, Contract
ORDER BY InternetService, churn_rate_pct DESC;
*/
