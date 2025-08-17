/*
1. **Monthly Customer Rank by Spend**
   - For each month (based on `order_date`), rank customers by **total order value** in that month using `RANK()`.
   - Output: month (YYYY-MM), customer_id, total_monthly_spend, rank_in_month.*/

SELECT 
    TO_CHAR(o.order_date, 'YYYY-MM') AS month,
    o.customer_id,
    SUM(oi.quantity * oi.unit_price) AS total_monthly_spend,
    RANK() OVER (
        PARTITION BY TO_CHAR(o.order_date, 'YYYY-MM')
        ORDER BY SUM(oi.quantity * oi.unit_price) DESC
    ) AS rank_in_month
FROM orders o
JOIN order_items oi 
    ON o.order_id = oi.order_id
GROUP BY month, o.customer_id
ORDER BY month, rank_in_month;

/*
/2. **Share of Basket per Item**
   - For each order, compute each item's **revenue share** in that order:
     `item_revenue / order_total` using `SUM() OVER (PARTITION BY order_id)`.*/

SELECT order_id,product_id,quantity,unit_price,(quantity * unit_price) AS item_revenue,
    SUM(quantity * unit_price) OVER (PARTITION BY order_id) AS order_total,
    ROUND(
        (quantity * unit_price) * 1.0/ SUM(quantity * unit_price) OVER (PARTITION BY order_id),2
    ) AS revenue_share
FROM order_items
ORDER BY order_id, product_id;


/*
3. **Time Between Orders (per Customer)**
   - Show days since the **previous order** for each customer using `LAG(order_date)` and `AGE()`.*/

SELECT customer_id, order_id, order_date,
    LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS previous_order_date,
    AGE(order_date, LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date)) AS time_since_previous,
    EXTRACT(DAY FROM AGE(order_date, LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date))) AS days_since_previous
FROM orders
ORDER BY customer_id, order_date;


/*
4. **Product Revenue Quartiles**
   - Compute total revenue per product and assign **quartiles** using `NTILE(4)` over total revenue.*/

SELECT oi.product_id,p.product_name,
    SUM(oi.quantity * oi.unit_price) AS total_revenue,
    NTILE(4) OVER (ORDER BY SUM(oi.quantity * oi.unit_price) DESC) AS revenue_quartile
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY oi.product_id, p.product_name
ORDER BY total_revenue DESC;

/*
5. **First and Last Purchase Category per Customer**
   - For each customer, show the **first** and **most recent** product category they've bought using `FIRST_VALUE` and `LAST_VALUE` over `order_date`.*/

SELECT DISTINCT o.customer_id, c.full_name,
    FIRST_VALUE(p.category) OVER (
        PARTITION BY o.customer_id 
        ORDER BY o.order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS first_category,
    LAST_VALUE(p.category) OVER (
        PARTITION BY o.customer_id 
        ORDER BY o.order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS last_category
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN customers c ON o.customer_id = c.customer_id
ORDER BY o.customer_id;

