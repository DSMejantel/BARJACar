-- Mise à jour du bilan + purges. Appelé par index.sql UNIQUEMENT quand il y a du travail
-- (voir le garde-fou EXISTS dans index.sql), pour éviter des écritures/scans SQLite à chaque
-- chargement. Ce fichier ne produit aucun affichage : il ne fait que des calculs/écritures.

-- 1) Distance (repli Haversine) des trajets passés
UPDATE trajets SET distance_km = ROUND((6371 * ACOS(
        COS(dep_Lat * 0.0174532925) * COS(arr_Lat * 0.0174532925) *
        COS((arr_Lon * 0.0174532925) - (dep_Lon * 0.0174532925)) +
        SIN(dep_Lat * 0.0174532925) * SIN(arr_Lat * 0.0174532925)) * 1.25), 1)
WHERE distance_km IS NULL AND date(jour) <= date('now') AND dep_Lat IS NOT NULL AND arr_Lat IS NOT NULL;

-- 2) Bilan mensuel. On ne compte QUE la portion partagée du trajet : de l'aire de montée
--    jusqu'à la destination (vue resa_portion). Comptabilisation PAR RÉSERVATION VALIDÉE.
--
--    ENREGISTREMENT DIFFÉRÉ : on attend un délai de grâce après la date du trajet avant de
--    comptabiliser. Pendant ce délai, une annulation (qui supprime la réservation) empêche
--    tout simplement le trajet d'être compté — rien ne reste enregistré. Pour changer le
--    délai, modifier uniquement la ligne ci-dessous ('-1 day') ET le garde-fou dans index.sql.
SET seuil_compta = (SELECT date('now', '-1 day'));

-- 2a) Passager : sa propre portion aire de montée -> destination (une fois par réservation).
INSERT INTO bilan_mensuel (user_id, mois, km_passager)
SELECT passager, strftime('%Y-%m', jour), COALESCE(SUM(portion), 0)
FROM resa_portion
WHERE validation = 1 AND comptabilise = 0 AND passager IS NOT NULL
  AND date(jour) <= $seuil_compta AND distance_km IS NOT NULL
GROUP BY passager, strftime('%Y-%m', jour)
ON CONFLICT(user_id, mois) DO UPDATE SET km_passager = km_passager + excluded.km_passager;

-- 2b) CO2 épargné, attribué au conducteur : portion × places × 0.104 (arrondi par réservation
--     pour rester réversible), une fois par réservation.
INSERT INTO bilan_mensuel (user_id, mois, co2_kg)
SELECT conducteur, strftime('%Y-%m', jour), COALESCE(SUM(ROUND(portion * places * 0.104, 1)), 0)
FROM resa_portion
WHERE validation = 1 AND comptabilise = 0 AND conducteur IS NOT NULL
  AND date(jour) <= $seuil_compta AND distance_km IS NOT NULL
GROUP BY conducteur, strftime('%Y-%m', jour)
ON CONFLICT(user_id, mois) DO UPDATE SET co2_kg = co2_kg + excluded.co2_kg;

-- 2c) Marquer les réservations traitées (km passager + CO2 ci-dessus).
UPDATE resa SET comptabilise = 1
WHERE validation = 1 AND COALESCE(comptabilise, 0) = 0
  AND trajet_id IN (SELECT id FROM trajets WHERE date(jour) <= $seuil_compta AND distance_km IS NOT NULL);

-- 2d) Conducteur : la PLUS GRANDE portion partagée (aire -> destination) parmi ses passagers
--     validés, cumulée par incréments. On ajoute (max actuel - déjà crédité) puis on
--     mémorise le nouveau maximum, de sorte qu'une validation tardive d'un passager monté
--     plus tôt rallonge correctement le km conducteur sans jamais le compter deux fois.
INSERT INTO bilan_mensuel (user_id, mois, km_conducteur)
SELECT t.user_id, strftime('%Y-%m', t.jour),
       SUM((SELECT MAX(portion) FROM resa_portion p WHERE p.trajet_id = t.id AND p.validation = 1)
           - t.dist_conducteur_compte)
FROM trajets t
WHERE t.user_id IS NOT NULL AND date(t.jour) <= $seuil_compta AND t.distance_km IS NOT NULL
  AND (SELECT MAX(portion) FROM resa_portion p WHERE p.trajet_id = t.id AND p.validation = 1) > t.dist_conducteur_compte
GROUP BY t.user_id, strftime('%Y-%m', t.jour)
ON CONFLICT(user_id, mois) DO UPDATE SET km_conducteur = km_conducteur + excluded.km_conducteur;

UPDATE trajets SET dist_conducteur_compte =
       (SELECT MAX(portion) FROM resa_portion p WHERE p.trajet_id = trajets.id AND p.validation = 1)
WHERE date(jour) <= $seuil_compta AND distance_km IS NOT NULL
  AND (SELECT MAX(portion) FROM resa_portion p WHERE p.trajet_id = trajets.id AND p.validation = 1) > dist_conducteur_compte;

-- 3) Effacement des données personnelles des trajets de plus de 30 jours (stats déjà dans le bilan)
DELETE FROM resa WHERE trajet_id IN (SELECT id FROM trajets WHERE date(jour) <= date('now', '-30 days'));
DELETE FROM arrets WHERE trajet_id IN (SELECT id FROM trajets WHERE date(jour) <= date('now', '-30 days'));
DELETE FROM trajets WHERE date(jour) <= date('now', '-30 days');

-- 4) Aires privées (points de départ personnels) devenues orphelines
DELETE FROM aires WHERE coalesce(prive, 0) = 1 AND id NOT IN (SELECT aire_id FROM arrets WHERE aire_id IS NOT NULL);

-- 5) Notifications, sessions, codes et demandes périmés
DELETE FROM notifications WHERE created_at < datetime('now', '-30 days');
DELETE FROM login_session WHERE created_at < datetime('now', '-90 days');
DELETE FROM codes_verification WHERE created_at < datetime('now', '-1 day');
DELETE FROM besoins WHERE jour < date('now', '-1 days');
