SELECT CONCAT('ORIGINAL expected q1 rows ',COUNT(*)) FROM tors WHERE area>=400;
SELECT CONCAT('ORIGINAL expected q3 rows ',COUNT(*)) FROM regions;
DELETE FROM residents; DELETE FROM tors; DELETE FROM decrees; DELETE FROM regions;
INSERT INTO regions(region_id,region_name) VALUES (1,'RegionA'),(2,'RegionB'),(3,'RegionC'),(4,'RegionD'),(5,'RegionE'),(6,'RegionF'),(7,'RegionG');
INSERT INTO decrees(decree_number,decree_date) VALUES (1,'2026-01-01'),(2,'2026-01-01'),(3,'2026-01-01'),(4,'2026-01-01'),(5,'2026-01-01'),(6,'2026-01-01'),(7,'2026-01-01'),(8,'2026-01-01'),(9,'2026-01-01');
INSERT INTO tors(tor_id,tor_name,area,region_id,decree_number) VALUES (1,'TorA',400,1,1),(2,'TorB',400,1,2),(3,'TorC',399,2,3),(4,'TorD',NULL,2,4),(5,'TorE',500,3,5),(6,'TorF',200,4,6),(7,'TorG',200,5,7),(8,'TorH',200,6,8),(9,'TorI',200,6,9);
INSERT INTO residents(inn,name,jobs_created,investment_amount,tor_id) VALUES ('000000000001','TestA',2,100,1),('000000000002','TestB',3,300,1),('000000000003','TestC',5,100,2),('000000000004','TestD',0,500,3),('000000000005','TestE',2,100,5),('000000000006','TestF',1,100,5),('000000000007','TestG',1,200,6),('000000000008','TestH',1,200,7);