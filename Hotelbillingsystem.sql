
CREATE DATABASE myfirstSQLproject;
USE myfirstSQLproject;

-- Foods table
CREATE TABLE IF NOT EXISTS foods (
  s_no INT AUTO_INCREMENT PRIMARY KEY,
  food_item VARCHAR(50),
  price INT,
  food_code INT
);
select * from foods;
-- Sample data (include food_code explicitly)
INSERT INTO foods (food_item, price, food_code) VALUES
('Dosa', 30, 101),
('Idly', 20, 102),
('Pongal', 50, 103),
('Aappam', 60, 104),
('Idiyappam', 45, 105),
('Tea', 15, 106),
('Coffee', 20, 107),
('Vada', 20, 108),
('Parotta', 50, 109),
('Masaldosa', 70, 110);

-- Invoice table
CREATE TABLE IF NOT EXISTS invoicetable (
  invoice_number INT AUTO_INCREMENT PRIMARY KEY,
  buyer_name VARCHAR(40),
  total_bill DECIMAL(10,2) DEFAULT 0,
  quantity INT,
  bill_date DATETIME DEFAULT NOW()
);
select * from invoicetable;
-- Trigger log table (fixed syntax)
CREATE TABLE IF NOT EXISTS trigger_log (
  log_id INT AUTO_INCREMENT PRIMARY KEY,
  food_code INT,
  food_item VARCHAR(50),
  action VARCHAR(50),
  action_time DATETIME
);

-- Triggers: be sure to use delimiter when creating multi-statement routines
DELIMITER $$

CREATE TRIGGER trg_foods_insert
AFTER INSERT ON foods
FOR EACH ROW
BEGIN
  INSERT INTO trigger_log(food_code, food_item, action, action_time)
    VALUES (NEW.food_code, NEW.food_item, 'value inserted', NOW());
END$$

CREATE TRIGGER trg_foods_delete
AFTER DELETE ON foods
FOR EACH ROW
BEGIN
  INSERT INTO trigger_log(food_code, food_item, action, action_time)
    VALUES (OLD.food_code, OLD.food_item, 'value deleted', NOW());
END$$

DELIMITER ;

-- Stored procedures: start_bill, add_item, end_bill
DELIMITER $$

-- Start bill: creates a temporary table for this session and adds an invoice row
CREATE PROCEDURE start_bill (IN cust_name VARCHAR(100))
BEGIN
  -- create temporary table if not exists (session-scoped)
  CREATE TEMPORARY TABLE IF NOT EXISTS bill_items (
    food_code INT,
    food_item VARCHAR(50),
    quantity INT,
    price DECIMAL(10,2),
    subtotal DECIMAL(10,2)
  );

  INSERT INTO invoicetable (buyer_name, total_bill)
    VALUES (cust_name, 0);

  SELECT 'Bill started for Customer' AS Message, cust_name AS customer;
END$$

-- Add item procedure (fixed variable names and logic)
CREATE PROCEDURE add_item (IN fc INT, IN q INT)
BEGIN
  DECLARE fitems VARCHAR(50);
  DECLARE fprice DECIMAL(10,2);
  DECLARE sub DECIMAL(10,2);

  -- Fetch food name and price
  SELECT food_item, price INTO fitems, fprice
    FROM foods
    WHERE food_code = fc
    LIMIT 1;

  IF fitems IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Food code not found';
  ELSE
    SET sub = q * fprice;
    INSERT INTO bill_items(food_code, food_item, quantity, price, subtotal)
      VALUES (fc, fitems, q, fprice, sub);

    SELECT SUM(subtotal) AS Running_Total FROM bill_items;
  END IF;
END$$

-- End bill procedure (fix variable name use)
CREATE PROCEDURE end_bill()
BEGIN
  DECLARE TOTAL DECIMAL(10,2);

  SELECT IFNULL(SUM(subtotal),0) INTO TOTAL FROM bill_items;

  -- Update last invoice's total_bill
  UPDATE invoicetable
    SET total_bill = TOTAL
    WHERE invoice_number = (SELECT MAX(invoice_number) FROM invoicetable);

  DROP TEMPORARY TABLE IF EXISTS bill_items;

  SELECT 'Thank you! visit again' AS message, TOTAL AS final_bill;
END$$

DELIMITER ;

-- EXAMPLE USAGE
-- Start a bill
CALL start_bill('Oviya');

-- Add items by food_code, quantity
CALL add_item(101, 1);
CALL add_item(102, 1);
CALL add_item(103, 1);

-- End bill
CALL end_bill();

-- Check tables
SELECT * FROM foods;
SELECT * FROM invoicetable;
SELECT * FROM trigger_log;