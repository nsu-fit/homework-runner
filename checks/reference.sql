SELECT 'material_price_range '||min(price_per_unit)||'..'||max(price_per_unit) FROM material;
SELECT 'negative_material_values '||count(*) FROM material WHERE price_per_unit<0 OR quantity_in_stock<0;
SELECT 'invalid_order_dates '||count(*) FROM orders WHERE completion_deadline<order_date;
SELECT 'missing_order_dates '||count(*) FROM orders WHERE order_date IS NULL OR completion_deadline IS NULL;
SELECT 'negative_order_costs '||count(*) FROM orders WHERE total_cost<0;
SELECT 'negative_item_costs '||count(*) FROM order_item WHERE cost<0;
SELECT 'orders_without_items '||count(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_item i WHERE i.order_id=o.order_id);
SELECT 'orders_total_differs_from_items '||count(*) FROM orders o JOIN (SELECT order_id,sum(cost) AS total FROM order_item GROUP BY order_id) i USING(order_id) WHERE o.total_cost IS DISTINCT FROM i.total;
SELECT 'clients_without_orders '||count(*) FROM client c WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.client_id=c.client_id);
