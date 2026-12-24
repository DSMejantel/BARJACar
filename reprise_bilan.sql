-- Reprise historique du bilan CO2/km (trajets validés 5, 9, 13 ; mois purgés août-sept 2026)
-- Base : réservations validées par le conducteur (validation = 1).
-- À exécuter UNE SEULE FOIS sur la base de production.
BEGIN;
DELETE FROM bilan_mensuel WHERE mois <= '2026-10';
INSERT INTO bilan_mensuel(user_id,mois,km_conducteur,km_passager,co2_kg) VALUES('historique','2026-08',30.1,30.1,3.1);
INSERT INTO bilan_mensuel(user_id,mois,km_conducteur,km_passager,co2_kg) VALUES('historique','2026-09',8.9,8.9,0.9);
COMMIT;
