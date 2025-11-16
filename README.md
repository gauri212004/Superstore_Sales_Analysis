Superstore Sales Analysis – SQL End-to-End Project

This project demonstrates how to build a fully normalized relational database using the Superstore dataset, perform data cleaning, validation, transformation, and generate analytical insights using SQL.

The goal of this project is to simulate a real-world workflow:
Import → Clean → Normalize → Build Fact & Dimension Tables → Analyze.

Step-by-Step Workflow

1. Create and Select Database

CREATE DATABASE SuperstoreProject;
USE SuperstoreProject;

2. Create Staging Table

This table mirrors the CSV exactly.

CREATE TABLE Staging_Sales (
    row_id INT,
    order_id VARCHAR(20),
    order_date DATE,
    ship_date DATE,
    ship_mode VARCHAR(50),
    customer_id VARCHAR(20),
    customer_name VARCHAR(100),
    segment VARCHAR(50),
    country VARCHAR(50),
    city VARCHAR(50),
    state VARCHAR(50),
    postal_code VARCHAR(10),
    region VARCHAR(50),
    product_id VARCHAR(20),
    category VARCHAR(50),
    sub_category VARCHAR(50),
    product_name VARCHAR(200),
    sales DECIMAL(10, 2)
);

Upload CSV → Import into this table.

3. Data Quality Checks

A. Integrity & Date Range
SELECT
    COUNT(*) AS Total_Records,
    MIN(order_date) AS Start_Date,
    MAX(order_date) AS End_Date
FROM Staging_Sales;

B. Null Check for Critical Columns
SELECT COUNT(*)
FROM Staging_Sales
WHERE customer_id IS NULL OR product_id IS NULL;

C. Outlier Check
SELECT COUNT(*) AS Negative_Sales_Count
FROM Staging_Sales
WHERE sales < 0;


4. Fixing Inconsistent Product Names
Example: Two different names for the same product.

SELECT row_id
FROM Staging_Sales
WHERE product_id = 'FUR-CH-10001146'
  AND product_name = 'Global Value Mid-Back Manager''s Chair, Gray';
SET SQL_SAFE_UPDATES = 0;

UPDATE Staging_Sales
SET product_name = 'Global Task Chair, Black'
WHERE row_id IN (67);

SET SQL_SAFE_UPDATES = 1;


5. Normalization

A. Customers Table

CREATE TABLE Customers (
    customer_id VARCHAR(20) PRIMARY KEY,
    customer_name VARCHAR(100),
    segment VARCHAR(50)
);

INSERT INTO Customers
SELECT DISTINCT customer_id, customer_name, segment
FROM Staging_Sales;

B. Products Table

CREATE TABLE Products (
    product_id VARCHAR(20) PRIMARY KEY,
    category VARCHAR(50),
    sub_category VARCHAR(50),
    product_name VARCHAR(200)
);

INSERT INTO Products
SELECT DISTINCT product_id, category, sub_category, product_name
FROM Staging_Sales;

C. Geography Table
CREATE TABLE Geography (
    postal_code VARCHAR(10) PRIMARY KEY,
    country VARCHAR(50),
    city VARCHAR(50),
    state VARCHAR(50),
    region VARCHAR(50)
);

INSERT INTO Geography
SELECT DISTINCT postal_code, country, city, state, region
FROM Staging_Sales
WHERE postal_code IS NOT NULL;


6. Creating Fact Table — Orders

CREATE TABLE Orders (
    row_id INT PRIMARY KEY,
    order_id VARCHAR(20),
    order_date DATE,
    ship_date DATE,
    ship_mode VARCHAR(50),
    sales DECIMAL(10, 2),

    customer_id VARCHAR(20),
    product_id VARCHAR(20),
    postal_code VARCHAR(10),

    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id),
    FOREIGN KEY (product_id) REFERENCES Products(product_id),
    FOREIGN KEY (postal_code) REFERENCES Geography(postal_code)
);

INSERT INTO Orders
SELECT row_id, order_id, order_date, ship_date, ship_mode,
       sales, customer_id, product_id, postal_code
FROM Staging_Sales
WHERE postal_code IS NOT NULL;

Analytical SQL Queries

These queries answer real business questions.

1. Top 5 States by Sales

SELECT g.state, SUM(o.sales) AS Total_Sales
FROM Orders o
JOIN Geography g ON o.postal_code = g.postal_code
GROUP BY g.state
ORDER BY Total_Sales DESC
LIMIT 5;

2. Revenue by Product Category

SELECT p.category,
       SUM(o.sales) AS Total_Revenue,
       COUNT(o.order_id) AS Number_of_Orders
FROM Orders o
JOIN Products p ON o.product_id = p.product_id
GROUP BY p.category
ORDER BY Total_Revenue DESC;

3. Customer Segment Performance

SELECT c.segment,
       COUNT(DISTINCT c.customer_id) AS Unique_Customers,
       SUM(o.sales) AS Segment_Sales
FROM Orders o
JOIN Customers c ON o.customer_id = c.customer_id
GROUP BY c.segment
ORDER BY Segment_Sales DESC;

4. Average Sales per Region

SELECT g.region,
       AVG(o.sales) AS Avg_Sales_Per_Order
FROM Orders o
JOIN Geography g ON o.postal_code = g.postal_code
GROUP BY g.region
ORDER BY Avg_Sales_Per_Order DESC;


5. Shipping Time Analysis
SELECT ship_mode,
       AVG(DATEDIFF(ship_date, order_date)) AS Avg_Shipping_Days,
       MIN(DATEDIFF(ship_date, order_date)) AS Min_Shipping_Days,
       MAX(DATEDIFF(ship_date, order_date)) AS Max_Shipping_Days
FROM Orders
GROUP BY ship_mode
ORDER BY Avg_Shipping_Days ASC;

Key Learnings

How to structure a real data project
SQL normalization (1NF, 2NF, 3NF)
Fact & Dimension modeling
Data cleaning & deduplication
Analytical SQL for business insights
Understanding how raw data becomes a BI-ready database