-- TASK 1: interface orientation
SHOW TABLES;
DESCRIBE customer;
DESCRIBE customer_order;
DESCRIBE customer_order_line_item;
DESCRIBE merchandise_item;

-- TASK 2: built-in server functions
SELECT
    c.customer_name,
    UPPER(c.customer_name) AS upper_name,
    LENGTH(c.customer_name) AS name_length,
    NOW() AS current_timestamp
FROM customer c;

-- TASK 3: stored functions
DROP FUNCTION IF EXISTS cents_to_dollars;
DROP FUNCTION IF EXISTS calc_line_total;

DELIMITER //

CREATE FUNCTION cents_to_dollars(cents INT)
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    RETURN cents / 100.0;
END //

CREATE FUNCTION calc_line_total(qty INT, unit_price_cents INT)
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    RETURN qty * unit_price_cents / 100.0;
END //

DELIMITER ;

SELECT
    mi.description,
    cents_to_dollars(mi.unit_price) AS unit_price_decimal
FROM merchandise_item mi;

-- TASK 4: stored procedures
DROP PROCEDURE IF EXISTS get_order_details;
DROP PROCEDURE IF EXISTS get_order_total;
DROP PROCEDURE IF EXISTS update_item_price;

DELIMITER //

CREATE PROCEDURE get_order_details(IN p_order_id INT)
BEGIN
    SELECT
        c.customer_name,
        coli.customer_order_id,
        mi.description,
        coli.quantity,
        mi.unit_price / 100.0 AS unit_price_decimal,
        coli.quantity * mi.unit_price / 100.0 AS line_total
    FROM customer_order_line_item coli
    JOIN merchandise_item mi
        ON coli.merchandise_item_id = mi.merchandise_item_id
    JOIN customer_order co
        ON coli.customer_order_id = co.customer_order_id
    JOIN customer c
        ON co.customer_id = c.customer_id
    WHERE coli.customer_order_id = p_order_id
    ORDER BY mi.description;
END //

CREATE PROCEDURE get_order_total(IN p_order_id INT)
BEGIN
    SELECT
        coli.customer_order_id,
        ROUND(SUM(coli.quantity * mi.unit_price / 100.0), 2) AS order_total
    FROM customer_order_line_item coli
    JOIN merchandise_item mi
        ON coli.merchandise_item_id = mi.merchandise_item_id
    WHERE coli.customer_order_id = p_order_id
    GROUP BY coli.customer_order_id;
END //

CREATE PROCEDURE update_item_price(
    IN p_merchandise_item_id INT,
    IN p_new_unit_price INT
)
BEGIN
    UPDATE merchandise_item
    SET unit_price = p_new_unit_price
    WHERE merchandise_item_id = p_merchandise_item_id;
END //

DELIMITER ;

-- TASK 5: triggers and procedure calls
DROP TRIGGER IF EXISTS trg_reduce_inventory;
DROP TRIGGER IF EXISTS trg_restore_inventory;
DROP TRIGGER IF EXISTS trg_adjust_inventory_update;
DROP PROCEDURE IF EXISTS apply_sale_discount;

DELIMITER //

CREATE TRIGGER trg_reduce_inventory
AFTER INSERT ON customer_order_line_item
FOR EACH ROW
BEGIN
    UPDATE merchandise_item
    SET quantity_on_hand = quantity_on_hand - NEW.quantity
    WHERE merchandise_item_id = NEW.merchandise_item_id;
END //

CREATE TRIGGER trg_restore_inventory
AFTER DELETE ON customer_order_line_item
FOR EACH ROW
BEGIN
    UPDATE merchandise_item
    SET quantity_on_hand = quantity_on_hand + OLD.quantity
    WHERE merchandise_item_id = OLD.merchandise_item_id;
END //

CREATE TRIGGER trg_adjust_inventory_update
AFTER UPDATE ON customer_order_line_item
FOR EACH ROW
BEGIN
    UPDATE merchandise_item
    SET quantity_on_hand = quantity_on_hand + OLD.quantity - NEW.quantity
    WHERE merchandise_item_id = NEW.merchandise_item_id;
END //

CREATE PROCEDURE apply_sale_discount(
    IN p_merchandise_item_id INT,
    IN p_discount_percent DECIMAL(5,2)
)
BEGIN
    UPDATE merchandise_item
    SET unit_price = ROUND(unit_price * (1 - p_discount_percent / 100), 0)
    WHERE merchandise_item_id = p_merchandise_item_id;
END //

DELIMITER ;

CALL get_order_details(1);
CALL get_order_total(1);
CALL update_item_price(1, 2599);
CALL apply_sale_discount(1, 10.00);

-- TASK 6: common table expressions
WITH order_totals AS (
    SELECT
        coli.customer_order_id,
        ROUND(SUM(coli.quantity * mi.unit_price / 100.0), 2) AS order_total
    FROM customer_order_line_item coli
    JOIN merchandise_item mi
        ON coli.merchandise_item_id = mi.merchandise_item_id
    GROUP BY coli.customer_order_id
)
SELECT *
FROM order_totals
ORDER BY order_total DESC;

-- TASK 7: recursive common table expressions
WITH RECURSIVE numbers AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1
    FROM numbers
    WHERE n < 10
)
SELECT *
FROM numbers;