--Task:D

/*
1. **`sp_apply_category_discount(p_category TEXT, p_percent NUMERIC)`**
    - Reduce `unit_price` of **active** products in a category by `p_percent` (e.g., 10 = 10%). Prevent negative or zero prices using a `CHECK` at update time.*/

CREATE OR REPLACE PROCEDURE sp_apply_category_discount(p_category TEXT, p_percent NUMERIC)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_percent <= 0 OR p_percent >= 100 THEN
        RAISE EXCEPTION 'Discount percent must be between 0 and 100';
    END IF;

    UPDATE products
    SET unit_price = unit_price * (1 - p_percent/100.0)
    WHERE category = p_category
      AND is_active = TRUE
      AND unit_price * (1 - p_percent/100.0) > 0;  

    RAISE NOTICE 'Discount applied: %%% for category %', p_percent, p_category;
END;
$$;

/*
2. **`sp_cancel_order(p_order_id INT)`**
    - Set order `status` to `cancelled` **only if** it is not already `delivered`.
    - (Optional) Delete unpaid `payments` if any exist for that order (there shouldn’t be, but handle defensively).*/

CREATE OR REPLACE PROCEDURE sp_cancel_order(p_order_id INT)
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM orders WHERE order_id = p_order_id AND status = 'delivered') THEN
        RAISE NOTICE 'Order % already delivered. Cannot cancel.', p_order_id;
        RETURN;
    END IF;

    UPDATE orders
    SET status = 'cancelled'
    WHERE order_id = p_order_id
      AND status <> 'delivered';

    DELETE FROM payments
    WHERE order_id = p_order_id
      AND status = 'unpaid';

    RAISE NOTICE 'Order % cancelled and unpaid payments removed if any.', p_order_id;
END;
$$;


/*
3. **`sp_reprice_stale_products(p_days INT, p_increase NUMERIC)`**
    - For products **not ordered** in the last `p_days`, increase `unit_price` by `p_increase` percent.*/
CREATE OR REPLACE PROCEDURE sp_reprice_stale_products(p_days INT, p_increase NUMERIC)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_increase <= 0 THEN
        RAISE EXCEPTION 'Increase percent must be greater than 0';
    END IF;

    UPDATE products
    SET unit_price = unit_price * (1 + p_increase/100.0)
    WHERE product_id NOT IN (
        SELECT DISTINCT oi.product_id
        FROM order_items oi
        JOIN orders o ON oi.order_id = o.order_id
        WHERE o.order_date >= CURRENT_DATE - (p_days || ' days')::INTERVAL
    );

    RAISE NOTICE 'Increased prices of stale products by %%% if not ordered in last % days.', p_increase, p_days;
END;
$$;
