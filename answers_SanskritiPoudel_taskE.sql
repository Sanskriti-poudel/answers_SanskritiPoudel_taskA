--Task:E

/*
1. **Average Order Value by City (Delivered Only)**
    - Output: city, avg_order_value, delivered_orders_count. Order by `avg_order_value` desc. Use `HAVING` to keep cities with at least 2 delivered orders.*/
SELECT c.city,
    AVG(o_total.order_value) AS avg_order_value,
    COUNT(*) AS delivered_orders_count
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS order_value
    FROM order_items
    GROUP BY order_id
) o_total ON o.order_id = o_total.order_id
WHERE o.status = 'delivered'
GROUP BY c.city
HAVING COUNT(*) >= 2
ORDER BY avg_order_value DESC;

/*
2. **Category Mix per Customer**
    - For each customer, list categories purchased and the **count of distinct orders** per category. Order by customer and count desc.*/
SELECT o.customer_id,p.category,
    COUNT(DISTINCT o.order_id) AS order_count
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
GROUP BY o.customer_id, p.category
ORDER BY o.customer_id, order_count DESC;

/*
3. **Set Ops: Overlapping Customers**
    - Split customers into two sets: those who bought `Electronics` and those who bought `Fitness`. Show:
      - `UNION` of both sets,
      - `INTERSECT` (bought both),
      - `EXCEPT` (bought Electronics but not Fitness).*/

WITH electronics_customers AS (
    SELECT DISTINCT o.customer_id
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE p.category = 'Electronics'
),
fitness_customers AS (
    SELECT DISTINCT o.customer_id
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE p.category = 'Fitness'
)

SELECT customer_id, 'Union' AS set_type FROM electronics_customers
UNION
SELECT customer_id, 'Union' FROM fitness_customers

UNION ALL
SELECT customer_id, 'Intersect' AS set_type
FROM electronics_customers
INTERSECT
SELECT customer_id, 'Intersect'
FROM fitness_customers

UNION ALL
SELECT customer_id, 'Except' AS set_type
FROM electronics_customers
EXCEPT
SELECT customer_id, 'Except'
FROM fitness_customers;


