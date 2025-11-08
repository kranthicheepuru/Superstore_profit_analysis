create database store;
use store;
CREATE TABLE temp_superstore (
    OrderID VARCHAR(50),
    OrderDate DATE,
    ShipDate DATE,
    ShipMode VARCHAR(100),
    CustomerID VARCHAR(50),
    Segment VARCHAR(50),
    Country VARCHAR(100),
    City VARCHAR(100),
    State VARCHAR(100),
    Region VARCHAR(50),
    ProductID VARCHAR(50),
    Category VARCHAR(100),
    SubCategory VARCHAR(100),
    ProductName VARCHAR(255),
    Sales DECIMAL(12,5),
    Quantity INT,
    Discount DECIMAL(6,3),
    Profit DECIMAL(12,5)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Cleaned_Data_Final.csv'
INTO TABLE temp_superstore
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(OrderID, OrderDate, ShipDate, ShipMode, CustomerID, Segment,
 Country, City, State, Region, ProductID, Category, SubCategory,
 ProductName, Sales, Quantity, Discount, Profit);
 select count(*) from temp_superstore;
 
CREATE TABLE customer (
    Customer_Id VARCHAR(50) PRIMARY KEY,
    Segment VARCHAR(100)
);

INSERT IGNORE INTO customer (Customer_Id, Segment)
SELECT DISTINCT CustomerID, Segment
FROM temp_superstore;

select *from customer limit 10;

CREATE TABLE product (
    ProductID VARCHAR(50) PRIMARY KEY,
    Category VARCHAR(100),
    SubCategory VARCHAR(100),
    Product_Name VARCHAR(255)
);
SET sql_notes = 0;

INSERT IGNORE INTO product (ProductID, Category, SubCategory, Product_Name)
SELECT DISTINCT ProductID, Category, SubCategory, ProductName
FROM temp_superstore;

SET sql_notes = 1;

CREATE TABLE location (
    Location_Id INT AUTO_INCREMENT PRIMARY KEY,
    Country VARCHAR(100),
    City VARCHAR(100),
    State VARCHAR(100),
    Region VARCHAR(50)
);
INSERT IGNORE INTO location (Country, City, State, Region)
SELECT DISTINCT Country, City, State, Region
FROM temp_superstore;

DROP TABLE IF EXISTS order_table;

CREATE TABLE order_table (
    OrderID VARCHAR(50) PRIMARY KEY,
    OrderDate DATE,
    ShipDate DATE,
    ShipMode VARCHAR(100),
    Customer_Id VARCHAR(50),
    Location_Id INT,
    FOREIGN KEY (Customer_Id) REFERENCES customer(Customer_Id),
    FOREIGN KEY (Location_Id) REFERENCES location(Location_Id)
);

CREATE TABLE order_details (
    OrderDetail_Id INT AUTO_INCREMENT PRIMARY KEY,
    OrderID VARCHAR(50),
    ProductID VARCHAR(50),
    Sales DECIMAL(12,4),
    Quantity INT,
    Discount DECIMAL(6,3),
    Profit DECIMAL(12,5),
    FOREIGN KEY (OrderID) REFERENCES order_table(OrderID),
    FOREIGN KEY (ProductID) REFERENCES product(ProductID)
);

SET sql_notes = 0;

INSERT IGNORE INTO order_table (OrderID, OrderDate, ShipDate, ShipMode, Customer_Id, Location_Id)
SELECT DISTINCT
    OrderID,
    OrderDate,
    ShipDate,
    ShipMode,
    CustomerID,
    NULL
FROM temp_superstore;

SET sql_notes = 1;

UPDATE order_table o
JOIN temp_superstore t ON o.OrderID = t.OrderID
JOIN location l 
  ON t.City = l.City 
  AND t.State = l.State 
  AND t.Region = l.Region 
  AND t.Country = l.Country
SET o.Location_Id = l.Location_Id;

SELECT COUNT(*) AS total_rows, 
       SUM(CASE WHEN Location_Id IS NULL THEN 1 ELSE 0 END) AS null_locations
FROM order_table;


INSERT IGNORE INTO order_details (OrderID, ProductID, Sales, Quantity, Discount, Profit)
SELECT 
    t.OrderID,
    t.ProductID,
    t.Sales,
    t.Quantity,
    t.Discount,
    t.Profit
FROM temp_superstore t
JOIN order_table o ON t.OrderID = o.OrderID
JOIN product p ON t.ProductID = p.ProductID;
select *from order_details;


SELECT 
    (SELECT COUNT(*) FROM customer) AS customers,
    (SELECT COUNT(*) FROM product) AS products,
    (SELECT COUNT(*) FROM location) AS locations,
    (SELECT COUNT(*) FROM order_table) AS orders,
    (SELECT COUNT(*) FROM order_details) AS order_details;
    
#SALES, PROFITS, AND QUANTITY AS PER REGION
    
SELECT 
    l.Region,
    ROUND(SUM(o_d.Sales), 2) AS Total_Sales,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit,
    SUM(o_d.Quantity) AS Total_Quantity
FROM order_table o
JOIN order_details o_d ON o.OrderID = o_d.OrderID
JOIN location l ON o.Location_Id = l.Location_Id
GROUP BY l.Region
ORDER BY Total_Sales DESC;

#MONTHLY SALES TREND

SELECT 
    DATE_FORMAT(o.OrderDate, '%Y-%m') AS Month,
    ROUND(SUM(o_d.Sales), 2) AS Total_Sales,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit
FROM order_table o
JOIN order_details o_d ON o.OrderID = o_d.OrderID
GROUP BY Month
ORDER BY Month;

#MOST PROFITABLE PRODUCTS

SELECT 
    p.Product_Name,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit
FROM order_details o_d
JOIN product p ON o_d.ProductID = p.ProductID
GROUP BY p.Product_Name
ORDER BY Total_Profit DESC
LIMIT 20;

#LEAST PROFITABLE PRODUCTS

SELECT 
    p.Product_Name,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit
FROM order_details o_d
JOIN product p ON o_d.ProductID = p.ProductID
GROUP BY p.Product_Name
ORDER BY Total_Profit ASC
LIMIT 20;

#CHECKING FOR AVERAGE DISCOUNT PER PRODUCT

SELECT 
    p.Product_Name,
    ROUND(AVG(o_d.Discount), 2) AS Avg_Discount,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit
FROM order_details o_d
JOIN product p ON o_d.ProductID = p.ProductID
GROUP BY p.Product_Name
HAVING Total_Profit < 0
ORDER BY Avg_Discount DESC;

#YEAR PERFORMANCE SUMMARY

SELECT 
    YEAR(o.OrderDate) AS Year,
    ROUND(SUM(o_d.Sales), 2) AS Total_Sales,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit
FROM order_table o
JOIN order_details o_d ON o.OrderID = o_d.OrderID
GROUP BY Year
ORDER BY Year;

#SEASONAL ANALYSIS
SELECT 
    CONCAT(YEAR(o.OrderDate), '-Q', QUARTER(o.OrderDate)) AS Quarter,
    ROUND(SUM(o_d.Sales), 2) AS Total_Sales,
    ROUND(SUM(o_d.Profit), 2) AS Total_Profit
FROM order_table o
JOIN order_details o_d ON o.OrderID = o_d.OrderID
GROUP BY Quarter
ORDER BY Quarter;


