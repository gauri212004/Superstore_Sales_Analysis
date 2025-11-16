-- 1. Create the Database
CREATE DATABASE SuperstoreProject;

-- 2. Select the Database for use
USE SuperstoreProject;

-- 3. Create the Staging Table (Matches all columns in your CSV)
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

-- A. Check for Data Integrity and Range
SELECT
    COUNT(*) AS Total_Records,
    MIN(order_date) AS Start_Date,
    MAX(order_date) AS End_Date
FROM Staging_Sales;

-- B. Check for Nulls (E.g., if any records are missing critical IDs)
SELECT
    COUNT(*)
FROM Staging_Sales
WHERE customer_id IS NULL OR product_id IS NULL; -- Should ideally be 0

-- C. Check for Outliers (e.g., negative sales which might be returns, or errors)
SELECT
    COUNT(*) AS Negative_Sales_Count
FROM Staging_Sales
WHERE sales < 0;
-- NORMALIZATION --
CREATE TABLE Customers (
    customer_id VARCHAR(20) PRIMARY KEY,
    customer_name VARCHAR(100),
    segment VARCHAR(50)
);

INSERT INTO Customers (customer_id, customer_name, segment)
SELECT DISTINCT
    customer_id,
    customer_name,
    segment
FROM Staging_Sales;

CREATE TABLE Products (
    product_id VARCHAR(20) PRIMARY KEY,
    category VARCHAR(50),
    sub_category VARCHAR(50),
    product_name VARCHAR(200)
);

INSERT INTO Products (product_id, category, sub_category, product_name)
SELECT DISTINCT
    product_id,
    category,
    sub_category,
    product_name
FROM Staging_Sales;

SELECT 
    product_id, 
    category, 
    sub_category, 
    product_name,
    COUNT(*) AS Record_Count
FROM Staging_Sales
WHERE product_id = 'FUR-CH-10001146'
GROUP BY product_id, category, sub_category, product_name
HAVING COUNT(*) > 0;

SELECT row_id
FROM Staging_Sales
WHERE product_id = 'FUR-CH-10001146'
  AND product_name = 'Global Value Mid-Back Manager''s Chair, Gray';
  
  UPDATE Staging_Sales
SET product_name = 'Global Task Chair, Black'
WHERE row_id IN (67);

-- 1. Disable Safe Update Mode for this session
SET SQL_SAFE_UPDATES = 0;

-- 2. Run your specific update query (use your actual list of row_ids)
UPDATE Staging_Sales
SET product_name = 'Global Task Chair, Black'
WHERE row_id IN (67); -- Add all conflicting row_ids here

-- 3. Re-enable Safe Update Mode
SET SQL_SAFE_UPDATES = 1;

-- Now, proceed with the TRUNCATE and INSERT for the Products table
TRUNCATE TABLE Products;

INSERT INTO Products (product_id, category, sub_category, product_name)
SELECT DISTINCT 
    product_id, 
    category, 
    sub_category, 
    product_name 
FROM Staging_Sales;

CREATE TABLE Geography (
    postal_code VARCHAR(10) PRIMARY KEY,
    country VARCHAR(50),
    city VARCHAR(50),
    state VARCHAR(50),
    region VARCHAR(50)
);

INSERT INTO Geography (postal_code, country, city, state, region)
SELECT DISTINCT
    postal_code,
    country,
    city,
    state,
    region
FROM Staging_Sales
WHERE postal_code IS NOT NULL; 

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

INSERT INTO Orders (row_id, order_id, order_date, ship_date, ship_mode, sales, customer_id, product_id, postal_code)
SELECT
    row_id,
    order_id,
    order_date,
    ship_date,
    ship_mode,
    sales,
    customer_id,
    product_id,
    postal_code
FROM Staging_Sales
WHERE postal_code IS NOT NULL; -- Align with the Geography table

SELECT
    g.state,
    SUM(o.sales) AS Total_Sales
FROM Orders o
JOIN Geography g ON o.postal_code = g.postal_code
GROUP BY g.state
ORDER BY Total_Sales DESC
LIMIT 5;

SELECT
    p.category,
    SUM(o.sales) AS Total_Revenue,
    COUNT(o.order_id) AS Number_of_Orders
FROM Orders o
JOIN Products p ON o.product_id = p.product_id
GROUP BY p.category
ORDER BY Total_Revenue DESC;

SELECT
    c.segment,
    COUNT(DISTINCT c.customer_id) AS Unique_Customers,
    SUM(o.sales) AS Segment_Sales
FROM Orders o
JOIN Customers c ON o.customer_id = c.customer_id
GROUP BY c.segment
ORDER BY Segment_Sales DESC;

SELECT
    g.region,
    AVG(o.sales) AS Avg_Sales_Per_Order
FROM Orders o
JOIN Geography g ON o.postal_code = g.postal_code
GROUP BY g.region
ORDER BY Avg_Sales_Per_Order DESC;

SELECT
    ship_mode,
    AVG(DATEDIFF(ship_date, order_date)) AS Avg_Shipping_Days,
    MIN(DATEDIFF(ship_date, order_date)) AS Min_Shipping_Days,
    MAX(DATEDIFF(ship_date, order_date)) AS Max_Shipping_Days
FROM Orders
GROUP BY ship_mode
ORDER BY Avg_Shipping_Days ASC;