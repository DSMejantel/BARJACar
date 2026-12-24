-- Carte d'un trajet (tracé routier réel si mémorisé, sinon ligne droite départ -> arrivée).
-- Appelée via run_sql avec le paramètre id.

-- Cadrage serré sur le trajet : on calcule le centre et un zoom adaptés à l'étendue
-- réelle des points (départ, arrivée, arrêts). L'ajustement automatique de SQLPage
-- n'est pas fiable sur toutes les builds, d'où ce calcul explicite.
DROP TABLE IF EXISTS carte_pts;
CREATE TEMP TABLE carte_pts AS
    SELECT dep_Lat AS lat, dep_Lon AS lon FROM trajets WHERE id = $id AND dep_Lat IS NOT NULL
    UNION ALL
    SELECT arr_Lat, arr_Lon FROM trajets WHERE id = $id AND arr_Lat IS NOT NULL
    UNION ALL
    SELECT covoit_Lat, covoit_Lon FROM aires JOIN arrets ON aires.id = arrets.aire_id
        WHERE arrets.trajet_id = $id AND covoit_Lat IS NOT NULL;

-- Centre = milieu de la boîte englobante (repli : commune de Barjac 48000)
SET clat = coalesce((SELECT ROUND((MIN(lat) + MAX(lat)) / 2, 5) FROM carte_pts), 44.52);
SET clon = coalesce((SELECT ROUND((MIN(lon) + MAX(lon)) / 2, 5) FROM carte_pts), 3.46);
-- Étendue en degrés (longitude pondérée par ~cos(44.5°)), avec 40 % de marge.
-- Tout est numérique dans la sous-requête pour éviter toute comparaison de chaînes.
SET span = coalesce((SELECT MAX(MAX(lat) - MIN(lat), (MAX(lon) - MIN(lon)) * 0.71) FROM carte_pts), 0) * 1.4;

SELECT 'map' AS component, 'Aperçu du trajet' AS title,
    CAST($clat AS REAL) AS latitude, CAST($clon AS REAL) AS longitude,
    CASE
        WHEN CAST($span AS REAL) >= 4     THEN 6
        WHEN CAST($span AS REAL) >= 2     THEN 7
        WHEN CAST($span AS REAL) >= 1     THEN 8
        WHEN CAST($span AS REAL) >= 0.5   THEN 9
        WHEN CAST($span AS REAL) >= 0.25  THEN 10
        WHEN CAST($span AS REAL) >= 0.12  THEN 11
        WHEN CAST($span AS REAL) >= 0.05  THEN 12
        ELSE 13
    END AS zoom;

SELECT 'Trajet' AS title, 'green' AS color,
    coalesce(JSON(geojson),
             JSON('{"type":"LineString","coordinates":[[' || dep_Lon || ',' || dep_Lat || '],[' || arr_Lon || ',' || arr_Lat || ']]}')) AS geojson
    FROM trajets WHERE id = $id;

SELECT depart AS title, 'home' AS icon, 'teal' AS color, dep_Lat AS latitude, dep_Lon AS longitude FROM trajets WHERE id = $id;
SELECT arrivee AS title, 'flag' AS icon, 'red' AS color, arr_Lat AS latitude, arr_Lon AS longitude FROM trajets WHERE id = $id;
SELECT covoit AS title, 'bus-stop' AS icon, 'orange' AS color, covoit_Lat AS latitude, covoit_Lon AS longitude
    FROM aires JOIN arrets ON aires.id = arrets.aire_id WHERE arrets.trajet_id = $id;
