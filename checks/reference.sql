SELECT count(*) FROM tour WHERE price<0 OR date(start_date) IS NULL OR date(end_date) IS NULL OR start_date>end_date;
SELECT count(*) FROM booking b JOIN tour t USING(tour_id) WHERE tourists_count<=0 OR total_price<0 OR date(booking_date) IS NULL OR booking_date>start_date;
SELECT count(*) FROM hotel WHERE stars NOT BETWEEN 1 AND 5;
SELECT count(*) FROM booking b JOIN tour t USING(tour_id) WHERE total_price<>tourists_count*t.price;
SELECT count(*) FROM tour WHERE price<=100000;
SELECT count(*) FROM (SELECT client_id FROM booking GROUP BY client_id);
SELECT count(*) FROM (SELECT manager_id FROM client JOIN booking USING(client_id) GROUP BY manager_id);