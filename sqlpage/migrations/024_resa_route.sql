-- Portion partagée calculée par la ROUTE (API itinéraire IGN / Géoplateforme) plutôt qu'à
-- vol d'oiseau. La distance routière aire de montée -> destination est calculée et stockée
-- une seule fois, au moment de la réservation (resa_valider.sql), puis réutilisée par le
-- bilan sans rappeler l'API à chaque chargement.
ALTER TABLE resa ADD COLUMN dist_route_km REAL;

-- Nouvelle définition de la vue : on privilégie la distance routière si elle est connue,
-- sinon on retombe à vol d'oiseau (aire -> arrivée ×1.25), sinon sur la distance complète
-- du trajet.
DROP VIEW IF EXISTS resa_portion;
CREATE VIEW resa_portion AS
SELECT r.id AS resa_id, r.user_id AS passager, r.places, r.validation,
       COALESCE(r.comptabilise, 0) AS comptabilise,
       t.id AS trajet_id, t.user_id AS conducteur, t.jour, t.distance_km,
       CASE
         WHEN r.dist_route_km IS NOT NULL AND r.dist_route_km > 0 THEN r.dist_route_km
         WHEN a.covoit_Lat IS NOT NULL AND a.covoit_Lon IS NOT NULL AND t.arr_Lat IS NOT NULL
              THEN ROUND(6371 * ACOS(MIN(1.0,
                   COS(a.covoit_Lat * 0.0174532925) * COS(t.arr_Lat * 0.0174532925) *
                   COS((t.arr_Lon * 0.0174532925) - (a.covoit_Lon * 0.0174532925)) +
                   SIN(a.covoit_Lat * 0.0174532925) * SIN(t.arr_Lat * 0.0174532925))) * 1.25, 1)
         ELSE t.distance_km END AS portion
FROM resa r JOIN trajets t ON t.id = r.trajet_id
LEFT JOIN aires a ON a.id = r.aire;
