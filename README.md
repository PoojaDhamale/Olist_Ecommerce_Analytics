# Olist Ecommerce Analytics
An end-to-end analysis of the Olist Brazilian e-commerce dataset (about 100,000 orders, 2016 to 2018). Data is loaded into PostgreSQL, cleaned in layers, modelled as a star schema, analysed with SQL and presented in a 2-page Power BI dashboard.

**Tools:** PostgreSQL, SQL (CTEs, window functions), Power BI, DAX

All money values are in BRL (Brazilian Real).

## Dashboard

| Sales Overview | Delivery and Reviews |
| --- | --- |
| ![Sales Overview](images/page1_sales_overview.png) | ![Delivery and Reviews](images/page2_delivery_reviews.png) |

## Business questions

1. How much revenue did the business make, and how did it change month by month?
2. Which product categories and states bring in the most revenue?
3. How many orders are delivered late, and where?
4. Do late deliveries lead to worse customer reviews?
5. How many customers buy more than once?

## Key findings

All numbers are for delivered orders. Revenue means the sum of item price (freight is not included).

**Sales**
- Delivered revenue is **R$13.22M** from **96,478 orders**. Average order value is **R$137.04**.
- Monthly revenue grew from **R$112K (Jan 2017)** to **R$839K (Aug 2018)**. It peaked in **Nov 2017 (+52.37% MoM)** and dropped 26.50% in Dec 2017. From Feb 2018 the monthly change stayed between -12% and +15%.
- **SP** brings 38.33% of revenue. SP, RJ and MG together bring about 63%.
- **health_beauty** is the top category (R$1.23M, 9.33%). The top 10 categories make up about 62% of revenue.
- Only **3.00%** of customers (2,801 of 93,358) placed more than one order.

**Delivery and reviews**
- **6.77%** of delivered orders arrived late (6,534 of 96,470). Average delivery time is 12.5 days.
- Late orders have an average review of **2.27**, against **4.29** for on-time orders.
- **62.42%** of late orders get a low review (score 2 or below), against **9.27%** for on-time orders.
- Late and undelivered orders are 9.35% of reviews but about 43% of all low reviews.
- **MA** has the highest late rate (17.43%). **SP** has the most late orders (1,820) but a low rate (4.49%). **RJ** is second in volume (1,495) with a 12.11% rate.

Late delivery and low reviews move together. This does not prove that lateness is the only cause.

## How the data is organised

```
raw        exact copy of the 9 CSV files (text ids, no changes)
staging    views: renamed columns, flags, de-duplicated reviews
mart       tables: star schema used by SQL analysis and Power BI
```

**Star schema (mart)**

- `fact_orders`: one row per order (status, order date, delivery days, late flag, review score)
- `fact_order_items`: one row per order item (price, freight)
- `dim_customer`, `dim_product`, `dim_date`

Payments, sellers and geolocation tables are loaded in raw but left out of the mart. Joining payments to items would repeat rows and double count revenue.

## Data quality checks

Problems are flagged in staging instead of deleting rows.

| Check | Finding | Handling |
| --- | --- | --- |
| Cancelled orders with a delivered date | 6 orders | Late delivery is only calculated when status is delivered. This corrected an earlier count (96,476 to 96,470). |
| Delivered orders without a delivered date | 8 orders | Excluded from the late delivery base |
| Duplicate reviews | 99,224 rows for 98,673 orders | Kept the latest review per order |
| Products without a category | 610 products | Labelled `unknown` |
| Products without an English category name | 13 products | Kept the Portuguese name |
| Zero-value payments, undefined payment type | 9 and 3 rows | Flagged only |
| Orphan keys in the mart | 0 | Checked between fact and dimension tables |

## Definitions

- **Revenue:** sum of item price for delivered orders. Freight is not included.
- **Late order:** delivered date is after the estimated date, for delivered orders with a delivered date.
- **Low review:** review score of 2 or below.
- **Repeat customer:** a `customer_unique_id` with more than one delivered order.
- **Trend charts:** full months only, Jan 2017 to Aug 2018. MoM is shown from Feb 2017 because Dec 2016 had almost no orders.
- **State:** customer state, not seller state.

## DAX measures

`Delivered Revenue`, `Delivered Orders`, `AOV`, `Late Delivery %`, `Avg Delivery Days`, `Avg Review Score`, `Low Review %`, `Revenue LM`, `Revenue MoM %`. Dashboard numbers were checked against the SQL results.

## Repository structure

```
olist-sql-bi/
├── sql/
│   ├── 01.raw.sql
│   ├── 02.staging.sql
│   ├── 03.mart.sql
│   └── 04.analysis.sql
├── powerbi/
│   └── OLIST_DASHBOARD.pbix
├── images/
│   ├── page1_sales_overview.png
│   └── page2_delivery_reviews.png
└── README.md
```

## How to run

1. Download the dataset from [Kaggle: Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). The CSV files are not included in this repository.
2. Create a PostgreSQL database.
3. Extract all 9 CSV files into one folder, for example `C:\data\olist\`. In `sql/01.raw.sql`, replace `C:/path/to/olist/` in each `COPY` line with that folder's path. For example, if the files are in `C:\data\olist\`, use `C:/data/olist/` in the SQL paths. `COPY` reads files from the PostgreSQL server, so the account running PostgreSQL must be able to read that folder. Run the scripts in order: `01.raw.sql`, `02.staging.sql`, `03.mart.sql`, then `04.analysis.sql`.
4. Open `powerbi/OLIST_DASHBOARD.pbix` in Power BI Desktop. Update the PostgreSQL server and database name, and refresh.


## Author

**Pooja Dhamale**, final-year B.E. (AI and Data Science)
[LinkedIn](https://www.linkedin.com/in/pooja-dhamale-4384a5297) | [Portfolio](https://poojadhamale.github.io/Portfolio/)
