-- Nouveau modèle de calcul du bilan : on ne compte QUE la portion du trajet réellement
-- partagée avec des passagers, mesurée de l'aire de montée jusqu'à la destination.
--   - passager  : sa propre portion aire de montée -> destination ;
--   - conducteur: la PLUS GRANDE de ces portions parmi ses passagers validés ;
--   - CO2       : portion × places × 0.104 (attribué au conducteur).

-- Portion déjà créditée au conducteur pour chaque trajet. Permet un cumul par incréments :
-- si un passager monté plus tôt (portion plus grande) valide après coup, on ajoute juste
-- la différence au km conducteur.
ALTER TABLE trajets ADD COLUMN dist_conducteur_compte REAL DEFAULT 0;

-- Trajets déjà comptabilisés dans l'ancien modèle : soldés côté conducteur pour ne pas
-- recompter l'historique (le bilan déjà enregistré reste inchangé).
UPDATE trajets SET dist_conducteur_compte = 999999 WHERE comptabilise = 1;

-- Vue : portion aire de montée -> destination de chaque réservation (repli sur la distance
-- complète du trajet si la réservation n'a pas d'aire géolocalisée). Centralise la formule
-- pour que conducteur, passager et CO2 utilisent exactement le même calcul.
CREATE VIEW resa_portion AS
SELECT r.id AS resa_id, r.user_id AS passager, r.places, r.validation,
       COALESCE(r.comptabilise, 0) AS comptabilise,
       t.id AS trajet_id, t.user_id AS conducteur, t.jour, t.distance_km,
       CASE WHEN a.covoit_Lat IS NOT NULL AND a.covoit_Lon IS NOT NULL AND t.arr_Lat IS NOT NULL
            THEN ROUND(6371 * ACOS(MIN(1.0,
                 COS(a.covoit_Lat * 0.0174532925) * COS(t.arr_Lat * 0.0174532925) *
                 COS((t.arr_Lon * 0.0174532925) - (a.covoit_Lon * 0.0174532925)) +
                 SIN(a.covoit_Lat * 0.0174532925) * SIN(t.arr_Lat * 0.0174532925))) * 1.25, 1)
            ELSE t.distance_km END AS portion
FROM resa r JOIN trajets t ON t.id = r.trajet_id
LEFT JOIN aires a ON a.id = r.aire;
