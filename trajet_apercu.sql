-- Étape 2/5 : APERÇU du tracé réel entre le départ et l'arrivée, AVANT de choisir les aires.
-- Ne crée rien en base. Deux boutons côte à côte : « Retour » (-> trajet.sql) et « Continuer »
-- (-> trajet_2.sql, choix des aires). Les données transitent par l'URL.

SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));
-- Accès uniquement depuis le formulaire (POST)
SELECT 'redirect' AS component, 'trajet.sql' AS link WHERE sqlpage.request_method() <> 'POST';

SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

-- Fil des 5 étapes (Aperçu actif)
SELECT 'steps' AS component, TRUE AS counter, 'teal' AS color;
SELECT 'Trajet' AS title, 'directions' AS icon, 'Départ et arrivée' AS description;
SELECT 'Aperçu' AS title, 'map-search' AS icon, 'Vérification du tracé' AS description, TRUE AS active;
SELECT 'Aller' AS title, 'clock' AS icon, 'paramètres du ou des trajets' AS description;
SELECT 'Retour' AS title, 'history' AS icon, 'paramètres du ou des retours' AS description;
SELECT 'Validation' AS title, 'check' AS icon, 'Enregistrement' AS description;

-- Coordonnées : fournies par les suggestions, sinon géocodées via la Base Adresse Nationale.
SET dgeo = (SELECT sqlpage.fetch('https://api-adresse.data.gouv.fr/search/?limit=1&q=' || sqlpage.url_encode(:user_search_D)) WHERE coalesce(:dep_Lat, '') = '');
SET ageo = (SELECT sqlpage.fetch('https://api-adresse.data.gouv.fr/search/?limit=1&q=' || sqlpage.url_encode(:user_search_A)) WHERE coalesce(:arr_Lat, '') = '');
SET d_lon = coalesce(nullif(:dep_Lon, ''), json_extract($dgeo, '$.features[0].geometry.coordinates[0]'));
SET d_lat = coalesce(nullif(:dep_Lat, ''), json_extract($dgeo, '$.features[0].geometry.coordinates[1]'));
SET a_lon = coalesce(nullif(:arr_Lon, ''), json_extract($ageo, '$.features[0].geometry.coordinates[0]'));
SET a_lat = coalesce(nullif(:arr_Lat, ''), json_extract($ageo, '$.features[0].geometry.coordinates[1]'));

SELECT 'redirect' AS component, 'trajet.sql?erreur=adresse' AS link
WHERE $d_lat IS NULL OR $a_lat IS NULL;

-- Tracé routier réel (API itinéraire IGN / Géoplateforme)
SET route = sqlpage.fetch('https://data.geopf.fr/navigation/itineraire?resource=bdtopo-osrm&profile=car&optimization=fastest&distanceUnit=kilometer&getSteps=false&getBbox=false&geometryFormat=geojson&start=' || $d_lon || ',' || $d_lat || '&end=' || $a_lon || ',' || $a_lat);
SET geo = json_extract($route, '$.geometry');
SET dist = ROUND(CAST(json_extract($route, '$.distance') AS FLOAT), 1);

-- Récapitulatif
SELECT 'text' AS component,
    'De **' || replace(coalesce(:user_search_D, ''), '[', '&#91;') || '** à **' || replace(coalesce(:user_search_A, ''), '[', '&#91;') || '**'
    || CASE WHEN $dist IS NOT NULL THEN CHAR(10) || CHAR(10) || 'Distance routière estimée : ' || $dist || ' km' ELSE '' END AS contents_md;

-- Carte : tracé réel entre départ et arrivée
SET clat = ROUND((CAST($d_lat AS REAL) + CAST($a_lat AS REAL)) / 2, 5);
SET clon = ROUND((CAST($d_lon AS REAL) + CAST($a_lon AS REAL)) / 2, 5);
SET span = MAX(ABS(CAST($d_lat AS REAL) - CAST($a_lat AS REAL)), ABS(CAST($d_lon AS REAL) - CAST($a_lon AS REAL)) * 0.71) * 1.6;

SELECT 'map' AS component, 'Aperçu du trajet' AS title,
    CAST($clon AS REAL) AS longitude, CAST($clat AS REAL) AS latitude,
    CASE
        WHEN CAST($span AS REAL) >= 2    THEN 7
        WHEN CAST($span AS REAL) >= 1    THEN 8
        WHEN CAST($span AS REAL) >= 0.5  THEN 9
        WHEN CAST($span AS REAL) >= 0.25 THEN 10
        WHEN CAST($span AS REAL) >= 0.12 THEN 11
        WHEN CAST($span AS REAL) >= 0.05 THEN 12
        ELSE 13
    END AS zoom;

-- Tracé réel si disponible, sinon repli à vol d'oiseau
SELECT 'Itinéraire' AS title, 'teal' AS color, JSON($geo) AS geojson WHERE coalesce($geo, '') <> '';
SELECT 'Trajet (à vol d''oiseau)' AS title, 'teal' AS color,
    JSON('{"type":"LineString","coordinates":[[' || $d_lon || ',' || $d_lat || '],[' || $a_lon || ',' || $a_lat || ']]}') AS geojson
WHERE coalesce($geo, '') = '';

SELECT coalesce(:user_search_D, 'Départ') AS title, 'home' AS icon, 'teal' AS color, CAST($d_lat AS REAL) AS latitude, CAST($d_lon AS REAL) AS longitude;
SELECT coalesce(:user_search_A, 'Arrivée') AS title, 'flag' AS icon, 'red' AS color, CAST($a_lat AS REAL) AS latitude, CAST($a_lon AS REAL) AS longitude;

-- Paramètres transmis dans l'URL (adresses + coordonnées déjà résolues)
SET params = 'user_search_D=' || sqlpage.url_encode(coalesce(:user_search_D, ''))
          || '&user_search_A=' || sqlpage.url_encode(coalesce(:user_search_A, ''))
          || '&dep_Lon=' || $d_lon || '&dep_Lat=' || $d_lat
          || '&arr_Lon=' || $a_lon || '&arr_Lat=' || $a_lat;

-- Boutons côte à côte : Retour (étape précédente) et Continuer (choix des aires)
SELECT 'button' AS component, 'center' AS justify;
SELECT 'trajet.sql?' || $params AS link, 'Retour' AS title, 'arrow-left' AS icon, 'secondary' AS outline;
SELECT 'trajet_2.sql?' || $params AS link, 'Continuer' AS title, 'arrow-right' AS icon, 'teal' AS color;
