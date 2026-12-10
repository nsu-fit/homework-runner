SELECT 'order_status '||status||' '||count(*) FROM orders GROUP BY status ORDER BY status;
SELECT 'delivery_status '||delivery_status||' '||count(*) FROM deliveries GROUP BY delivery_status ORDER BY delivery_status;
SELECT 'vehicle_types '||count(DISTINCT vehicle_type) FROM couriers;
SELECT 'orders_without_items '||count(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id=o.order_id);
SELECT 'delivered_orders_with_incomplete_delivery '||count(*) FROM orders o LEFT JOIN deliveries d ON d.order_id=o.order_id WHERE o.status='delivered' AND (d.delivery_status IS DISTINCT FROM 'delivered' OR d.delivered_at IS NULL OR d.courier_id IS NULL);
SELECT 'delivery_status_timestamp_mismatch '||count(*) FROM deliveries WHERE (delivery_status='delivered') IS DISTINCT FROM (delivered_at IS NOT NULL);
SELECT 'delivery_before_order '||count(*) FROM deliveries d JOIN orders o USING(order_id) WHERE d.delivered_at<o.creation_time;
SELECT 'product_price_range '||min(selling_price)||'..'||max(selling_price) FROM products;
SELECT 'orders_discount_exceeds_gross '||count(*) FROM orders o JOIN (SELECT order_id,sum(quantity*selling_price_at_purchase) AS gross FROM order_items GROUP BY order_id) i USING(order_id) WHERE o.discount_amount>i.gross+o.delivery_fee;
