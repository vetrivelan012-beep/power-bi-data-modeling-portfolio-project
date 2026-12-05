# Data Catalog

Data dictionary for the **Power BI Data Modeling Portfolio Project**.

- **Schema type:** Multi-fact star schema (galaxy schema)
- **Naming convention:** snake_case. Prefixes: `dim_` (dimension), `fact_` (fact), `_key` suffix (surrogate key)
- **Source:** One Excel workbook with 15 raw tables, cleaned in Power Query
- **Tables:** 7 dimensions, 6 facts, 2 support tables

---

## Table Summary

| Table | Type | Grain (one row = ...) |
|---|---|---|
| dim_customer | Dimension | One customer |
| dim_product | Dimension | One product |
| dim_geo | Dimension | One city |
| dim_campaign | Dimension | One marketing campaign |
| dim_shipmode | Dimension | One order's shipping mode |
| dim_order_flags | Dimension | One order flag (channel and priority) |
| dim_date | Dimension | One calendar date |
| fact_sales | Fact | One order line |
| fact_order_process | Fact | One order |
| fact_inventory | Fact | One product per month |
| fact_campaign_spend | Fact | One campaign per date |
| fact_promotion_coverage | Fact | One campaign-product pair |
| fact_sales_targets | Fact | One revenue target per date |
| security | Support | One user-region mapping |
| _measures | Support | Holds DAX measures only |

---

## Dimension Tables

### dim_customer
Customer details, built by merging customer, contact, user and address queries (60 rows).

| Column | Description |
|---|---|
| customer_key | Surrogate key (index added in Power Query) |
| customer_id | Customer ID from the source system |
| customer_name | Customer company name |
| segment | Customer segment (SMB, Mid-Market, Enterprise) |
| account_manager | Account manager responsible for the customer |
| region | Customer region (used for row-level security) |
| credit_limit | Credit limit allowed for the customer |
| payment_terms | Agreed payment terms |
| phone | Customer phone number |
| street | Street address |

### dim_product
Product details.

| Column | Description |
|---|---|
| product_key | Surrogate key |
| product_code | Product code from the source system |
| product_name | Product name |
| brand | Product brand |
| category | Product category |
| subcategory | Product subcategory |
| price | Product price |
| primary_supplier | Main supplier of the product |

### dim_geo
City and region lookup.

| Column | Description |
|---|---|
| geo_key | Surrogate key |
| city_name | City name |
| region_name | Region the city belongs to |

### dim_campaign
Marketing campaign details.

| Column | Description |
|---|---|
| campaign_key | Surrogate key |
| campaign_name | Campaign name |
| channel | Marketing channel used |
| budget | Planned campaign budget |
| start_date | Campaign start date |
| end_date | Campaign end date |

### dim_shipmode
Shipping method for each order.

| Column | Description |
|---|---|
| order_id | Order the shipping mode applies to |
| ship_mode | Shipping method |

### dim_order_flags
Order attributes grouped into one small dimension.

| Column | Description |
|---|---|
| flag_key | Surrogate key |
| channel_name | Name of the sales channel |
| order_channel | Channel through which the order was placed |
| priority | Order priority |

### dim_date
Calendar table used by the fact tables for time analysis.

| Column | Description |
|---|---|
| Date | Calendar date (primary key) |
| month | Month |
| quarter | Quarter |
| year | Year |

---

## Fact Tables

### fact_sales
Sales at order-line level (200 rows). Keys were added by merging the dimensions in Power Query.

| Column | Description |
|---|---|
| line_id | Unique ID of the order line |
| order_id | Order the line belongs to |
| order_date | Date the order was placed (links to dim_date) |
| customer_id | Customer who placed the order (links to dim_customer) |
| product_key | Product sold (links to dim_product) |
| flag_key | Order flag (links to dim_order_flags) |
| bill_to_city_key | Billing city (links to dim_geo) |
| ship_to_city_key | Shipping city (links to dim_geo) |
| discount | Discount applied to the line |
| line_total | Total value of the line |

### fact_order_process
Order lifecycle dates, from order to payment.

| Column | Description |
|---|---|
| order_id | Order ID |
| customer_id | Customer who placed the order (links to dim_customer) |
| order_date | Date the order was placed |
| ship_date | Date the order was shipped |
| delivery_date | Date the order was delivered |
| invoice_date | Date the invoice was issued |
| pay_date | Date payment was received |
| order_to_pay | Time from order to payment (calculated column) |

### fact_inventory
Monthly stock levels.

| Column | Description |
|---|---|
| month | Inventory month |
| product_key | Product (links to dim_product) |
| unit | Units in stock |

### fact_campaign_spend
Daily marketing performance and spend.

| Column | Description |
|---|---|
| campaign_key | Campaign (links to dim_campaign) |
| date | Date of the spend (links to dim_date) |
| impressions | Number of ad impressions |
| clicks | Number of clicks |
| spend | Amount spent |

### fact_promotion_coverage
Which products are covered by which campaigns.

| Column | Description |
|---|---|
| campaign_key | Campaign (links to dim_campaign) |
| product_key | Product (links to dim_product) |

### fact_sales_targets
Revenue targets for comparing against actual sales.

| Column | Description |
|---|---|
| date | Target date (links to dim_date) |
| target_revenue | Revenue target for that date |

---

## Support Tables

### security
Lookup table used for row-level security (RLS). It maps each user to one region.

| Column | Description |
|---|---|
| region | Region the user is allowed to see |
| user_email | Email of the user |

### _measures
A table that holds all DAX measures in one place (the underscore keeps it at the top of the field list).

| Measure | Description |
|---|---|
| total_sales | Total sales value |
| total_orders | Total number of orders |
| total_active_customer | Number of customers with activity |
| base_total_customer | Base count of all customers |

---

## Relationships

All relationships are one-to-many, from a dimension (one side) to a fact (many side).

| One side | Many side |
|---|---|
| dim_customer | fact_sales, fact_order_process |
| dim_product | fact_sales, fact_inventory, fact_promotion_coverage |
| dim_geo | fact_sales (bill-to city and ship-to city) |
| dim_campaign | fact_campaign_spend, fact_promotion_coverage |
| dim_shipmode | fact_sales |
| dim_order_flags | fact_sales, fact_order_process |
| dim_date | fact_sales, fact_order_process, fact_inventory, fact_campaign_spend, fact_sales_targets |

---

## DAX Calculations

All measures are stored in the `_measures` table.

```DAX
total_sales = SUM(fact_sales[line_total])

total_orders = DISTINCTCOUNT(fact_sales[order_id])

base_total_customer = COUNTROWS(dim_customer)

total_active_customer = DISTINCTCOUNT(fact_sales[customer_id])
```

**Calculated column** in `fact_order_process`:

```DAX
order_to_pay = DATEDIFF(fact_order_process[order_date], fact_order_process[pay_date], DAY)
```

---

## Row-Level Security

Regional row-level security (RLS) controls which data each user can see.

- **Security table:** `security` maps each `user_email` to a `region`
- **Role:** `regional_access`
- **Filter on `dim_customer`:**

```DAX
dim_customer[region] = LOOKUPVALUE(security[region], security[user_email], USERPRINCIPALNAME())
```

- **How it works:** the formula finds the logged-in user's region in `security` and filters `dim_customer` to that region. The filter then flows to the fact tables through the relationships, so each user only sees their own region's data
- **Note:** this setup assumes each user has one region. A user listed with more than one region would see no data
- **Testing:** validated with **View as** in Power BI Desktop using sample user emails
