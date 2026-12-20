# E-Commerce Customer & Sales Analysis

## Project Overview

This project analyzes an e-commerce business using PostgreSQL. It focuses on customer behavior, order performance, product sales, revenue, and payment activity.

The project follows a structured SQL workflow: data quality checks, data cleaning, and business analysis.

The goal is to transform raw e-commerce data into reliable information that can support business decisions.

## Tools & Technologies

- **Database:** PostgreSQL
- **Database Hosting:** Neon
- **Language:** SQL
- **Version Control:** Git and GitHub

## Dataset Overview

The project uses five raw CSV datasets containing **11,535 records**.

| Raw Table | Records |
|---|---:|
| Customers | 665 |
| Orders | 2,418 |
| Products | 16 |
| Order Items | 6,026 |
| Payments | 2,410 |
| **Total** | **11,535** |

## Project Workflow

### 1. Data Quality Checks

The raw tables were examined to identify:

- Missing values
- Duplicate records
- Invalid dates
- Invalid numeric values
- Inconsistent customer information
- Referential integrity issues

### 2. Data Cleaning

Five clean tables were created from the raw tables. The original raw tables were preserved.

| Clean Table | Records |
|---|---:|
| clean_customers | 650 |
| clean_orders | 2,400 |
| clean_products | 16 |
| clean_order_items | 6,005 |
| clean_payments | 2,400 |
| **Total** | **11,471** |

Key cleaning decisions:

- Removed duplicate records.
- Trimmed unnecessary spaces from text values.
- Converted valid dates and numeric values into appropriate data types.
- Converted invalid dates and missing optional values to NULL where appropriate.
- Resolved conflicting customer email records using non-placeholder values.
- Preserved unusual negative order-item values for traceability rather than deleting them automatically.
- Checked relationships between the cleaned tables.

### 3. Business Analysis

The business analysis uses the cleaned tables to investigate:

- Overall sales and revenue performance
- Monthly sales trends
- Customer purchasing behavior
- Customer segmentation
- Product and category performance
- Order status performance
- Sales channel performance
- Payment status and payment methods

## Revenue and KPI Definitions

To maintain consistent business reporting, the project uses the following definitions:

- **Gross Revenue:** Quantity × Unit Price
- **Net Revenue:** Gross Revenue × (1 − Discount Rate)
- Missing discount rates are treated as 0.
- **Recognized Sales:** Completed orders with positive quantities and positive unit prices.
- **Units Sold:** Sum of qualifying positive quantities.
- **Average Order Value (AOV):** Net revenue divided by the number of distinct completed orders containing at least one qualifying sales line.

Returned, cancelled, or otherwise non-completed orders are excluded from recognized sales revenue.

Payment activity is analyzed separately from sales revenue.

## Database Structure

The project contains five raw tables and five corresponding cleaned tables.

Raw tables:
- raw_customers
- raw_orders
- raw_products
- raw_order_items
- raw_payments

Clean tables:
- clean_customers
- clean_orders
- clean_products
- clean_order_items
- clean_payments

## Repository Structure

```text
ecommerce_analysis/
│
├── README.md
│
├── data/
│   ├── raw_customers.csv
│   ├── raw_orders.csv
│   ├── products.csv
│   ├── raw_order_items.csv
│   └── raw_payments.csv
│
└── sql/
    ├── 01_data_quality_check/
    │   └── 01_data_quality_checks.sql
    │
    ├── 02_data_cleaning/
    │   └── 02_data_cleaning.sql
    │
    └── 03_business_analysis/
        └── 03_business_analysis.sql
```

## How to Run the Project

1. Create a PostgreSQL database.
2. Import the five CSV datasets into the corresponding raw tables.
3. Run `01_data_quality_checks.sql`.
4. Run `02_data_cleaning.sql` to create the clean tables.
5. Run `03_business_analysis.sql` to perform the business analysis.

The SQL scripts are organized in execution order.

## Important Notes

- Raw tables are preserved and are not modified by the cleaning process.
- Clean tables are used for business analysis.
- Missing values are handled according to their meaning rather than automatically deleted.
- Unusual negative order-item values are preserved for further investigation.
- Revenue calculations follow consistent sales and discount definitions.

## Author

**GitHub:** https://github.com/Deeqa-goodax

**LinkedIn:** https://www.linkedin.com/in/deeqa-ahmed-mohamed-87326031b?utm_source=share&utm_campaign=share_via&utm_content=profile&utm_medium=android_app