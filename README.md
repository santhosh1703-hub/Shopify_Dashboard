# Shopify Store Analytics Dashboard

## Project Overview

An end-to-end Shopify analytics project built with Python, MySQL and Power BI. Raw store data is cleaned in Python, modeled and queried in SQL, and presented in a 4-page interactive Power BI dashboard covering sales, products, customers, marketing, discounts and refunds from January 2023 to December 2025.

## Tools Used

- Python (Pandas, NumPy)
- MySQL
- Power BI
- Excel / CSV
- Data Cleaning
- Data Analysis
- Data Visualization

## Project Workflow

1. **Data cleaning (Python):** load 6 raw CSV files, run quality checks, clean and save the results
2. **Data modeling and analysis (SQL):** build fact and dimension tables in MySQL and answer business questions
3. **Visualization (Power BI):** build a 4-page interactive dashboard

## Data Cleaning (Python)

- Loaded 6 raw files: customers, products, orders, order items, discount codes and refunds
- Checked for duplicates, nulls, negative amounts and invalid quantity and price ranges
- Checked relationships (orders to customers, items to orders and products, refunds to orders)
- Checked that `total_price = subtotal - discount + shipping + tax` and that order subtotals match the sum of line items
- Removed duplicate orders and **voided orders**, and kept only items and refunds of valid orders
- Filled missing discount codes with `NONE` and trimmed text fields
- Created new columns: `order_date`, `order_month`, `order_year`, `gross_profit`, `margin_pct`, `full_name`
- Built a date dimension (2023-01-01 to 2025-12-31) with year, quarter, month, weekday and weekend flag
- Validated the final data and saved cleaned CSV files

## SQL Analysis

Database: `analytics_project`

Tables: `dim_customer`, `dim_product`, `dim_discount`, `dim_date`, `fact_orders`, `fact_order_items`, `fact_refunds`

Business questions answered:

- Total orders, revenue, average order value and customers
- Monthly revenue and orders
- Top 10 products by units sold, and category performance
- Quarterly revenue with year-over-year growth
- Net revenue after refunds by month
- Revenue by device and traffic source
- Weekday vs weekend performance
- Refund rate by shipping country
- Products most often bought together
- Customer acquisition source performance
- Marketing opt-in vs non-opt-in customers
- Average days between first and second order
- Customer lifetime value buckets
- Best product in each category
- At-risk customers (2+ orders, inactive for 90+ days)
- Shipping and tax by country
- Order status breakdown
- Low-margin, high-volume products (price review candidates)
- AOV for new vs returning orders and discounted vs full-price orders

## Key Analysis (Dashboard)

**Executive Overview**
- Total Revenue, Orders, Average Order Value, Customers, Repeat Rate, Gross Margin
- Monthly Revenue and Orders
- Revenue by Country
- Revenue by Traffic Source
- Revenue by Year
- Orders by Device

**Product Performance**
- Item Revenue, Gross Profit, Gross Margin %, Units Sold, Top 10 Share
- Top 10 Products by Revenue
- Revenue vs Gross Profit by Category
- Units vs Margin %
- Category Share

**Customer Analysis**
- Repeat Rate, Returning Share, Champions, At Risk, High Risk Churn, Month-1 Retention
- Cohort Retention %
- Revenue by RFM Segment
- New vs Returning Orders

**Marketing, Discounts and Refunds**
- Discount Given, Discount %, AOV with No Code, Refund Amount, Refund Rate
- Orders and AOV by Discount Code
- Revenue by Traffic Source
- Refund Amount by Reason
- Discount % of Sales by Month

## Key Insights

- The store generated **$3.67M revenue** from **14,974 orders** and **7,711 customers**, with an average order value of **$245.15**
- Revenue grew every year: **$0.53M (2023)**, **$1.25M (2024)** and **$1.89M (2025)**
- Gross margin is **51.2%**, with **$1.79M gross profit** on **3.49M item revenue** and **37K units** sold
- The **United States** is the largest market, far ahead of Canada, the UK, Germany, Australia and India
- **Mobile** drives most orders, followed by desktop and tablet
- **Email** and **Direct** are the top revenue sources, followed by Organic Search and Paid Social; Google Ads and Referral contribute the least
- **Electronics** is the top category (about half of revenue), and the **top 10 products make up 59.2%** of item revenue
- **Electronics Item 006** is the best-selling product by a wide margin
- The **repeat rate is 40.2%** and returning customers place **49.9%** of orders, but **month-1 retention is only 14.5%**
- **Champions** (1,399 customers) bring the most revenue, followed by **At Risk** (1,784 customers), which makes win-back campaigns a key opportunity
- **4,363 customers** are flagged as high churn risk
- Discounts total **$197K (5.6% of sales)**, with sharp spikes of about 17% in **November** each year (Black Friday)
- **FREESHIP** orders have the highest AOV among discount codes, while **BF25** has the lowest
- Refunds total **$187K (7.2% rate)**, and **Wrong Size** is the top reason, followed by Changed Mind and Not As Described

## Dataset

Shopify store data covering customers, products, orders, order items, discount codes and refunds from January 2023 to December 2025, cleaned into 7 tables (including a date dimension).

## Dashboard

Created an interactive 4-page Power BI dashboard with page navigation buttons to generate sales, product, customer and marketing insights from Shopify data.

## Project Structure

```
├── shopify_data/            # raw CSV files
├── cleaned_data/            # cleaned CSV files
├── data_cleaning.py         # Python cleaning script
├── sql_analysis.sql         # SQL queries
├── images/                  # dashboard screenshots
└── README.md
```

## How to Run

1. Install the requirements: `pip install pandas numpy mysql-connector-python`
2. Place the raw CSV files in `shopify_data/` and run `data_cleaning.py`
3. Load the files from `cleaned_data/` into MySQL (database `analytics_project`)
4. Run `sql_analysis.sql`
5. Connect Power BI to the cleaned data and open the dashboard

## Skills

Python | SQL | Power BI | Data Cleaning | Data Analysis | Data Visualization | Dashboard Development

## Dashboard Preview

### Executive Overview
![Executive Overview](Shopify_Overview Dashboard.png)

### Product Performance
![Product Performance](shopify_Product_performance.png)

### Customer Analysis
![Customer Analysis](shopify_Customer_Analysis.png)

### Marketing, Discounts and Refunds
![Marketing, Discounts and Refunds](shopify_MDR.png)
