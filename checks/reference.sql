SELECT count(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_item i WHERE i.order_id=o.order_id);
SELECT count(*) FROM book b WHERE NOT EXISTS (SELECT 1 FROM authorship a WHERE a.book_id=b.book_id);
SELECT count(*) FROM book b WHERE NOT EXISTS (SELECT 1 FROM book_genre g WHERE g.book_id=b.book_id);
SELECT count(*) FROM book b WHERE NOT EXISTS (SELECT 1 FROM storage_book s WHERE s.book_id=b.book_id);
SELECT count(*) FROM book b JOIN storage_book s USING(book_id) WHERE s.quantity>0 AND b.retail_price<=1000;
SELECT count(DISTINCT customer_id) FROM orders JOIN order_item USING(order_id);
SELECT count(DISTINCT genre_id) FROM book_genre JOIN order_item USING(book_id);