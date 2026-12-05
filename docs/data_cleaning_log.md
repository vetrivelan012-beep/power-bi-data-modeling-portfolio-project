# Data Cleaning Log

## Power Query Workflow

1. **Loaded the raw data:** imported all 15 raw tables from the Excel workbook into Power Query
2. **Kept the raw queries untouched:** created a **reference** of each raw query and did all changes on the reference, so the original data is never changed
3. **Cleaned and combined:** filtered rows, merged queries, expanded columns, removed unused columns, renamed columns to snake_case and fixed data types
4. **Built the final tables:** shaped the references into clean `dim_` and `fact_` tables, with surrogate keys added where needed
5. **Organized the queries into folders:** dimensions, facts and support tables
6. **Disabled load on the raw queries:** only the final tables load into the model, so the model stays clean and light

Each section below shows the cleaning steps for one final table. The M code for each table is in the [`power_query/`](../power_query) folder.
This log covers the four main tables with the most transformation steps (`dim_customer`, `dim_product`, `fact_sales` and `fact_order_process`).
---

## dim_customer

**Source:** reference to `CUST_MASTER` | **Code:** [`dim_customer.m`](../power_query/dim_customer.m)

| Step | What I did | Why |
|---|---|---|
| 1. Filtered rows | Removed `CustomerID = 9999` | Removes a non-customer record |
| 2. Merged and expanded `customer_contacts` | Joined on `CustomerID`, brought in contact name and email | Add contact details |
| 3. Merged and expanded `user_details` | Joined `CustomerID` to `UserID`, brought in credit limit and phone | Add credit limit and phone |
| 4. Merged and expanded `Address` | Joined on `AddressID`, brought in street and city name | Add address details |
| 5. Merged and expanded `cities` | Joined on city name, brought in region name | Add region (used for row-level security) |
| 6. Removed columns | Dropped `AddressID`, `hash_key`, `source_id` | Technical columns that don't help the report |
| 7. Renamed columns | Changed names to snake_case (for example, `CustomerID` to `customer_id`) | Consistent naming |
| 8. Added index | Created an index column and renamed it `customer_key` | Surrogate key for relationships |
| 9. Reordered columns | Key first, then ID, name, segment and the rest | Easy to read |

All joins are **left outer joins**, so no customer is lost when a match is missing. Final result: 13 columns.

## Note:
| 1. Filtered rows | Removed `CustomerID = 9999` | filtered dummy rows |

---

## dim_product

**Source:** reference to `products` | **Code:** [`dim_product.m`](../power_query/dim_product.m)

| Step | What I did | Why |
|---|---|---|
| 1. Filtered rows | Removed `ProductCode = "ZZZ-000"` | Removes a dummy product record |
| 2. Merged and expanded `subcategories` | Joined on subcategory name, brought in the category | Add category to each product |
| 3. Capitalized each word | Applied Proper Case to the category column | Consistent text formatting |
| 4. Removed helper column | Dropped the extra `CategorySubcategory.2` column | Not needed after the join |
| 5. Added index | Created an index column and renamed it `product_key` | Surrogate key for relationships |
| 6. Removed columns | Dropped `ProductDescription`, `hash_key`, `source_id` | Technical columns that don't help the report |
| 7. Renamed columns | Changed names to snake_case (for example, `UnitPrice` to `price`) | Consistent naming |
| 8. Filtered rows | Removed `ELE-901` and `HOM-902` | Removes invalid product records |

## Note:
| 1. Filtered rows | Removed `ProductCode = "ZZZ-000"` | removed duplicate product |
| 8. Filtered rows | Removed `ELE-901` and `HOM-902` | removed duplicate product |
---

## fact_sales

**Source:** reference to `order_line_items` | **Code:** [`fact_sales.m`](../power_query/fact_sales.m) | **Grain:** one row per order line

| Step | What I did | Why |
|---|---|---|
| 1. Merged and expanded `orders` | Joined on `OrderID`, brought in customer name, cities, order date, channel, status and priority | Add order details to each line |
| 2. Merged and expanded `dim_customer` | Matched customer name, brought in `customer_id` | Link each line to a customer |
| 3. Merged and expanded `dim_product` | Matched product name, brought in `product_key` | Link each line to a product |
| 4. Merged and expanded `dim_order_flags` | Matched channel, status and priority, brought in `flag_key` | Link each line to its order flag |
| 5. Merged and expanded `dim_geo` (twice) | Matched ship-to city and bill-to city, brought in `geo_key` each time | Two city keys: `ship_to_city_key` and `bill_to_city_key` |
| 6. Removed columns | Dropped product name, customer name, city names, region, channel, status, priority and order total | Text is now replaced by keys |
| 7. Renamed and reordered columns | Changed names to snake_case, keys placed first | Consistent naming and easy reading |
| 8. Changed type | Set `order_date` to Date | Needed for the relationship with `dim_date` |

All joins are **left outer joins**, so no order line is lost when a match is missing. Final result: 13 columns.

---

## fact_order_process

**Source:** reference to `orders` | **Code:** [`fact_order_process.m`](../power_query/fact_order_process.m) | **Grain:** one row per order

| Step | What I did | Why |
|---|---|---|
| 1. Kept needed columns | Kept only customer name, `OrderID` and `OrderDate` | Remove columns not needed for this fact |
| 2. Merged and expanded `dim_customer` | Matched customer name, brought in `customer_id` | Link each order to a customer |
| 3. Merged and expanded `shipments` | Joined on `OrderID`, brought in ship date and delivery date | Add shipping dates |
| 4. Merged and expanded `INVOICES` | Joined on `OrderID`, brought in invoice ID and invoice date | Add invoice dates |
| 5. Merged and expanded `payments` | Joined on `InvoiceID`, brought in pay date | Add payment date |
| 6. Renamed columns | Changed names to snake_case | Consistent naming |
| 7. Removed columns | Dropped `invoice_id` and `customer_name` | Not needed after joining |
| 8. Reordered columns | order_id, customer_id, then the dates in process order | Easy to read |

All joins are **left outer joins**. The calculated column `order_to_pay` is added later in the model with DAX.

## Validation

Checked key columns in the fact tables after the merges: no blank keys, and row counts match the source (200 order lines).
