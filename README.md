# Power BI Data Modeling Portfolio Project

An end-to-end data modeling and ETL project. I took 15 raw Excel tables, cleaned and transformed them in Power Query, and built a multi-fact star schema (galaxy schema) with DAX measures and regional row-level security (RLS) in Power BI.

![Model view](images/model_view.png)

## Project Overview

- **Source data:** One Excel workbook with 15 raw tables (orders, order lines, shipments, invoices, payments, customers, products, and more)
- **Goal:** Turn raw, disconnected tables into a clean, analysis-ready model for sales, inventory, campaign and order-process analysis
- **Tools:** Power BI Desktop (Power Query, Data Model, DAX)

## Project Workflow

### Step 1: Prepare & Explore
*Open the mess and understand the data*
- Opened the messy model and prepared the workspace
- Imported the 15 raw Excel tables into Power Query
- Created a **reference** of every raw query and **disabled load** on the raw tables, so the original data stays untouched and only clean tables load into the model

### Step 2: Dimensions
*Build them clean, one by one*
- Understood the business and the data first
- Spotted which tables are dimensions and which are facts
- Grouped the tables that describe one entity (for example, customer, contacts, address and city)
- Reshaped each group into one clean dimension (filter rows, merge queries, expand columns, remove/rename/reorder columns)
- Added index columns as surrogate keys (for example, `customer_key`, `product_key`)
- Cleaned every dimension to the same standards, including snake_case naming

### Step 3: Facts
*Build, connect, and test the numbers*
- Picked each business event and read its grain (what one row represents)
- Built each fact table from the detail tables
- Connected every dimension to the facts with one-to-many relationships
- Tested the facts so the numbers never break

### Step 4: Polish
*Secure it and validate the model*
- Re-checked the standards across all tables
- Added the date dimension (`dim_date`)
- Built the DAX measures in a dedicated `_measures` table
- Added regional row-level security
- Final validation of the model

## Modeling Rules I Followed

1. **Build a star schema:** a fact table in the middle, dimensions around it
2. **Understand before you change:** always read the grain first
3. **Every column earns its place:** if it doesn't help the report, drop it (for example, technical columns like `hash_key` and `source_id`)
4. **Protect the numbers:** know the totals up front and re-check them after every change

### Protect the Core
- Understand the business and domain first
- Build only core facts and dimensions
- Use a separate model for special cases
- Protect the core data model

## Naming Convention

All tables and columns use **snake_case**, with prefixes that show each table's role:

| Prefix | Meaning | Example |
|---|---|---|
| `dim_` | Dimension table | `dim_customer` |
| `fact_` | Fact table | `fact_sales` |
| `_key` suffix | Surrogate key | `customer_key` |

## Data Model

**Schema type:** Multi-fact star schema (galaxy schema), where several fact tables share common dimensions.

| Type | Tables |
|---|---|
| Dimensions (7) | `dim_customer`, `dim_product`, `dim_geo`, `dim_campaign`, `dim_shipmode`, `dim_order_flags`, `dim_date` |
| Facts (6) | `fact_sales`, `fact_order_process`, `fact_inventory`, `fact_campaign_spend`, `fact_promotion_coverage`, `fact_sales_targets` |
| Support (2) | `security` (RLS mapping), `_measures` (DAX measures) |

All relationships are one-to-many, from a dimension to a fact. `dim_date` is shared across the fact tables for time analysis.

Full details for every table and column are in the [Data Catalog](docs/data_catalog.md).

## Power Query

Every `dim_` and `fact_` table is built from a reference to a raw query. The queries are organized in folders: raw tables, `02_Dimensions`, `03_Facts` and `04_Support`.

- Step-by-step cleaning for the main tables: [Data Cleaning Log](docs/data_cleaning_log.md)
- M code: [`power_query/`](power_query)

![Power Query - dim_customer](images/power_query_dim_customer.png)

## DAX Calculations

All measures are stored in the `_measures` table.

```DAX
total_sales = SUM(fact_sales[line_total])

total_orders = DISTINCTCOUNT(fact_sales[order_id])

base_total_customer = COUNTROWS(dim_customer)

total_active_customer = DISTINCTCOUNT(fact_sales[customer_id])
```

Calculated column in `fact_order_process`:

```DAX
order_to_pay = DATEDIFF(fact_order_process[order_date], fact_order_process[pay_date], DAY)
```

## Row-Level Security

Regional RLS controls which data each user can see.

- **Security table:** `security` maps each `user_email` to a `region`
- **Role:** `regional_access`
- **Filter on `dim_customer`:**

```DAX
dim_customer[region] = LOOKUPVALUE(security[region], security[user_email], USERPRINCIPALNAME())
```

- **How it works:** the formula finds the logged-in user's region and filters `dim_customer` to that region. The filter flows to the fact tables through the relationships
- **Note:** this setup assumes each user has one region

## Repository Structure

```
power-bi-data-modeling-portfolio-project/
├── datasets/
│   └── raw_data.xlsx                         # all 15 raw tables
├── docs/
│   ├── data_catalog.md                       # data dictionary
│   └── data_cleaning_log.md                  # Power Query cleaning steps
├── images/                                   # screenshots
├── power_query/                              # M code for the main tables
├── data_modeling_portfolio_project.pbix      # Power BI file
├── LICENSE
└── README.md
```

## Skills Demonstrated

- Dimensional modeling: star schema / galaxy schema, grain, surrogate keys
- ETL in Power Query: references, merges, cleaning, type fixes, staging raw tables vs. clean tables
- Data quality: filtering invalid records, snake_case standards, validation checks
- Data documentation: data catalog and cleaning log
- DAX measures and row-level security

## Author

**Arul Vetrivelan**
Aspiring Data Engineer, Singapore
GitHub: [vetrivelan012-beep](https://github.com/vetrivelan012-beep)
