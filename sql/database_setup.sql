-- MySQL 8.4. Use a new database and launch the client from the repository root.
CREATE DATABASE revenue360 CHARACTER SET utf8mb4;
USE revenue360;

CREATE TABLE customers (
  customer_id INT PRIMARY KEY,
  age INT NULL,
  city VARCHAR(64) NOT NULL,
  region VARCHAR(64) NOT NULL,
  segment VARCHAR(64) NOT NULL,
  registration_date DATE NOT NULL
);
LOAD DATA LOCAL INFILE 'data/cleaned/customers_cleaned.csv' INTO TABLE customers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (customer_id, @age, city, region, segment, registration_date) SET age=NULLIF(@age,'');

CREATE TABLE products (
  product_id INT PRIMARY KEY,
  product_name VARCHAR(64) NOT NULL,
  category VARCHAR(64) NOT NULL,
  brand VARCHAR(64) NOT NULL,
  catalog_price DECIMAL(16,2) NOT NULL,
  catalog_cost DECIMAL(16,2) NOT NULL
);
LOAD DATA LOCAL INFILE 'data/cleaned/products_cleaned.csv' INTO TABLE products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (product_id, product_name, category, brand, catalog_price, catalog_cost);

CREATE TABLE stores (
  store_id INT PRIMARY KEY,
  store_name VARCHAR(64) NOT NULL,
  city VARCHAR(64) NOT NULL,
  region VARCHAR(64) NOT NULL,
  store_format VARCHAR(64) NOT NULL,
  opening_date DATE NOT NULL
);
LOAD DATA LOCAL INFILE 'data/cleaned/stores_cleaned.csv' INTO TABLE stores
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (store_id, store_name, city, region, store_format, opening_date);

CREATE TABLE promotions (
  promotion_id INT PRIMARY KEY,
  promotion_name VARCHAR(64) NOT NULL,
  promotion_type VARCHAR(64) NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  discount_rate DECIMAL(5,4) NOT NULL
);
LOAD DATA LOCAL INFILE 'data/cleaned/promotions_cleaned.csv' INTO TABLE promotions
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (promotion_id, promotion_name, promotion_type, start_date, end_date, discount_rate);

CREATE TABLE orders (
  order_id INT PRIMARY KEY,
  customer_id INT NOT NULL,
  store_id INT NOT NULL,
  order_date DATE NOT NULL,
  channel VARCHAR(64) NOT NULL,
  status VARCHAR(64) NOT NULL,
  payment_method VARCHAR(64) NOT NULL,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
  FOREIGN KEY (store_id) REFERENCES stores(store_id),
  INDEX(order_date)
);
LOAD DATA LOCAL INFILE 'data/cleaned/orders_cleaned.csv' INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (order_id, customer_id, store_id, order_date, channel, status, payment_method);

CREATE TABLE order_items (
  order_item_id INT PRIMARY KEY,
  order_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT NOT NULL,
  unit_price DECIMAL(16,2) NOT NULL,
  unit_cost DECIMAL(16,2) NOT NULL,
  discount_rate DECIMAL(5,4) NOT NULL,
  promotion_id INT NULL,
  FOREIGN KEY (order_id) REFERENCES orders(order_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id),
  FOREIGN KEY (promotion_id) REFERENCES promotions(promotion_id)
);
LOAD DATA LOCAL INFILE 'data/cleaned/order_items_cleaned.csv' INTO TABLE order_items
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (order_item_id, order_id, product_id, quantity, unit_price, unit_cost, discount_rate, @promotion_id) SET promotion_id=NULLIF(@promotion_id,'');

CREATE TABLE returns (
  return_id INT PRIMARY KEY,
  order_item_id INT NOT NULL,
  return_date DATE NOT NULL,
  returned_quantity INT NOT NULL,
  refund_amount DECIMAL(16,2) NOT NULL,
  return_reason VARCHAR(64) NOT NULL,
  recoverable INT NOT NULL,
  FOREIGN KEY (order_item_id) REFERENCES order_items(order_item_id),
  UNIQUE(order_item_id)
);
LOAD DATA LOCAL INFILE 'data/cleaned/returns_cleaned.csv' INTO TABLE returns
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (return_id, order_item_id, return_date, returned_quantity, refund_amount, return_reason, recoverable);

CREATE TABLE sales_targets (
  target_id INT PRIMARY KEY,
  store_id INT NOT NULL,
  month DATE NOT NULL,
  category VARCHAR(64) NOT NULL,
  revenue_target DECIMAL(16,2) NOT NULL,
  gross_profit_target DECIMAL(16,2) NOT NULL,
  FOREIGN KEY (store_id) REFERENCES stores(store_id),
  UNIQUE(store_id,month,category)
);
LOAD DATA LOCAL INFILE 'data/cleaned/sales_targets_cleaned.csv' INTO TABLE sales_targets
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (target_id, store_id, month, category, revenue_target, gross_profit_target);

CREATE TABLE operating_expenses (
  expense_id INT PRIMARY KEY,
  store_id INT NOT NULL,
  month DATE NOT NULL,
  expense_type VARCHAR(64) NOT NULL,
  amount DECIMAL(16,2) NOT NULL,
  FOREIGN KEY (store_id) REFERENCES stores(store_id),
  UNIQUE(store_id,month,expense_type)
);
LOAD DATA LOCAL INFILE 'data/cleaned/operating_expenses_cleaned.csv' INTO TABLE operating_expenses
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES (expense_id, store_id, month, expense_type, amount);

SELECT 'customers' AS source_table, COUNT(*) AS imported FROM customers
UNION ALL
SELECT 'products' AS source_table, COUNT(*) AS imported FROM products
UNION ALL
SELECT 'stores' AS source_table, COUNT(*) AS imported FROM stores
UNION ALL
SELECT 'promotions' AS source_table, COUNT(*) AS imported FROM promotions
UNION ALL
SELECT 'orders' AS source_table, COUNT(*) AS imported FROM orders
UNION ALL
SELECT 'order_items' AS source_table, COUNT(*) AS imported FROM order_items
UNION ALL
SELECT 'returns' AS source_table, COUNT(*) AS imported FROM returns
UNION ALL
SELECT 'sales_targets' AS source_table, COUNT(*) AS imported FROM sales_targets
UNION ALL
SELECT 'operating_expenses' AS source_table, COUNT(*) AS imported FROM operating_expenses;

-- Sales at line grain for Power BI. Keep claims separate in the model.
CREATE VIEW completed_lines AS
SELECT i.*, o.order_date, o.store_id, o.customer_id, o.channel,
       i.quantity*i.unit_price AS gross,
       ROUND(i.quantity*i.unit_price*i.discount_rate,2) AS discount_amount
FROM order_items i JOIN orders o ON o.order_id=i.order_id
WHERE o.status='Completed';

-- One return at most per item, enforced by a unique key.
CREATE VIEW line_finance AS
SELECT l.*, COALESCE(r.returned_quantity,0) AS returned,
       COALESCE(r.refund_amount,0) AS refund,
       l.gross-l.discount_amount-COALESCE(r.refund_amount,0) AS revenue,
       (l.quantity-COALESCE(r.recoverable*r.returned_quantity,0))*l.unit_cost AS cogs
FROM completed_lines l LEFT JOIN returns r ON l.order_item_id=r.order_item_id;
