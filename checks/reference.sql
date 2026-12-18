SELECT 'ORIGINAL expected q1 rows '||count(*) FROM "Услуга" WHERE "Базовая цена">=1000;
SELECT 'ORIGINAL expected q3 rows '||count(*) FROM "Животное";
TRUNCATE "Ветеринар","Владелец","Животное","Приём","Услуга","Услуги_приёма" CASCADE;
INSERT INTO "Владелец"("Владелецid","Фамилия","Имя") VALUES (1,'Owner','Test');
INSERT INTO "Ветеринар"("Ветеринарid","Фамилия","Имя","Отчество") VALUES (1,'VetA','First','Middle'),(2,'VetB','Second',NULL);
INSERT INTO "Животное"("Животноеid","Владелецid","Кличка","Вид") VALUES (1,1,'PetA','Cat'),(2,1,'PetB','Dog'),(3,1,'PetC','Cat'),(4,1,'PetD','Dog'),(5,1,'PetE','Cat');
INSERT INTO "Услуга"("Услугаid","Название","Базовая цена") VALUES (1,'ServiceA',1000),(2,'ServiceB',1000),(3,'ServiceC',999),(4,'ServiceD',1500),(5,'ServiceE',3000),(6,'Unused',9999);
INSERT INTO "Приём"("Приёмid","Животноеid","Ветеринарid","Дата и время","Статус") VALUES (10,1,1,'2026-01-01 09:00','Completed'),(11,1,1,'2026-02-01 10:00','Planned'),(12,1,2,'2026-02-01 10:00','Cancelled'),(20,2,1,'2026-03-01 11:00','Completed'),(30,3,2,'2026-03-02 12:00','Completed'),(50,5,1,'2026-04-01 13:00','Planned'),(51,5,2,'2026-03-01 13:00','Completed');
INSERT INTO "Услуги_приёма" VALUES (10,1,2,100),(11,2,1,600),(12,1,2,200),(12,3,3,200),(20,4,1,600),(50,5,2,50),(51,3,1,0);