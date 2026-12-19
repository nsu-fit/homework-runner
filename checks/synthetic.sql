SET search_path=autoprokat,public;
TRUNCATE rental_service, rental, car, employee, driver_license_category, driver_license, client, filial, extra_service RESTART IDENTITY CASCADE;
INSERT INTO filial (filial_id,city,address,phone) VALUES (1,'Новосибирск','Alpha','0'),(2,'Новосибирск','Beta','0'),(3,'Новосибирск','Empty','0'),(4,'Томск','Gamma','0');
INSERT INTO client (client_id,full_name,birth_date,passport,phone) VALUES (1,'C1','1990-01-01','P1','11'),(2,'C2','1990-01-01','P2','22'),(3,'C3','1990-01-01','P3','33'),(4,'C4','1990-01-01','P4','44'),(5,'C5','1990-01-01','P5','55');
INSERT INTO employee (employee_id,full_name,position,hire_date,filial_id) VALUES (1,'E','Manager','2020-01-01',1);
INSERT INTO car (car_id,vin,plate,brand,model,year,car_class,price_per_day,status,filial_id) VALUES
(1,'V1','A1','B','M',2020,'economy',10,'ready',2),
(2,'V2','A2','B','M',2020,'economy',10,'ready',1),
(3,'V3','A3','A','M',2020,'economy',10,'ready',2),
(4,'V4','A4','A','N',2020,'economy',1,'maintenance',1),
(5,'V5','A5','A','N',2020,'comfort',1,'ready',1),
(6,'V6','A6','A','N',2020,'economy',1,'ready',4);
INSERT INTO rental (rental_id,client_id,employee_id,pickup_filial_id,return_filial_id,car_id,start_at,plan_end_at,actual_end_at,daily_rate,status) VALUES
(1,1,1,1,1,1,'2026-01-01','2026-01-04','2026-01-02 00:01',100,'closed'),
(2,2,1,1,1,2,'2026-01-01','2026-01-04','2026-01-03',100,'closed'),
(3,3,1,2,1,3,'2026-01-01','2026-01-04','2026-01-01 01:00',200,'closed'),
(4,4,1,2,1,3,'2026-01-02','2026-01-04','2026-01-02 01:00',200,'closed'),
(5,5,1,3,1,6,'2026-01-01','2026-01-04',NULL,9999,'reserved'),
(6,1,1,4,4,6,'2026-01-01','2026-01-04',NULL,9999,'cancelled');
INSERT INTO extra_service (service_id,name,price_per_day) VALUES(1,'Synthetic extra',1000);
INSERT INTO rental_service (rental_id,service_id,quantity,price_per_day) VALUES (3,1,2,1000);
