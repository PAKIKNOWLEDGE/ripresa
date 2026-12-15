
ALTER TABLE `chartplays` ADD COLUMN `judged_accuracy` REAL;
ALTER TABLE `chartplays` ADD COLUMN `judged_score` REAL;

DELETE FROM `chartplays`;
