SELECT 'service_price_range '||min(price)||'..'||max(price) FROM services;
SELECT 'negative_prices '||count(*) FROM services WHERE price<0;
SELECT 'negative_appointment_amount '||count(*) FROM appointments WHERE amount<0;
SELECT 'appointments_without_amount '||count(*) FROM appointments WHERE amount IS NULL;
SELECT 'double_booked_slots '||count(*) FROM (SELECT id_cosmetologist,appointment_datetime FROM appointments GROUP BY 1,2 HAVING count(*)>1) s;
SELECT 'clients_with_multiple_appointments '||count(*) FROM (SELECT id_client FROM appointments GROUP BY 1 HAVING count(*)>1) s;
SELECT 'cosmetologists_without_appointments '||count(*) FROM cosmetologists c WHERE NOT EXISTS (SELECT 1 FROM appointments a WHERE a.id_cosmetologist=c.id_cosmetologist);
