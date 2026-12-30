-- Page aussi accessible directement : le groupe est relu dans la session, jamais dans l'URL
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);

SELECT 
    'button' AS component,
    'sm'     AS size,
    'pill'   AS shape WHERE $group_id>0;
SELECT
    'Je demande un nouveau point de covoiturage' AS title,
    '/aires/demande.sql' AS link,
    'circle-plus' AS icon,
    'teal' AS outline WHERE $group_id>0;

-- Recherche d'adresse (BAN) : le champ se complète via adresse.js puis se soumet
-- automatiquement ; la carte se recentre sur le lieu trouvé.
SELECT 'form' AS component, '/aires_rechercher.sql' AS action, 'Rechercher' AS validate, 'teal' AS validate_color, 'carte-recherche' AS class;
SELECT 'hidden' AS type, 'c_lat' AS name, coalesce($c_lat, '') AS value;
SELECT 'hidden' AS type, 'c_lon' AS name, coalesce($c_lon, '') AS value;
SELECT 'text' AS type, 'user_search_C' AS name, 'Chercher un lieu (adresse)' AS label, 'Adresse (rue ou lieu-dit), Ville (Code postal, commune)' AS placeholder, 'map-pin' AS prefix_icon;

-- Effacer la recherche (le bouton « Me localiser » est intégré à la barre de zoom de la
-- carte par js/geoloc.js).
SELECT 'button' AS component, 'sm' AS size WHERE coalesce($c_lat, '') <> '';
SELECT 'Effacer la recherche' AS title, '/index.sql?tab=5' AS link, 'x' AS icon, 'secondary' AS outline WHERE coalesce($c_lat, '') <> '';

SELECT 'map' AS component,
  'Les lieux de covoiturage' AS title,
  coalesce(NULLIF($c_lon, ''), '3.410306') AS longitude,
  coalesce(NULLIF($c_lat, ''), '44.502909') AS latitude,
  CASE WHEN coalesce($c_lat, '') <> '' THEN 14 ELSE 11 END AS zoom;

-- Repère sur le lieu recherché / la position GPS
SELECT 'Ma position' AS title,
  $c_lat AS latitude,
  $c_lon AS longitude,
  'current-location' AS icon,
  'red' AS color
WHERE coalesce($c_lat, '') <> '' AND coalesce($c_lon, '') <> '';

SELECT covoit AS title,
  covoit_Lat AS latitude,
  covoit_Lon AS longitude,
  'bus-stop' AS icon
FROM aires WHERE coalesce(prive, 0) = 0 AND coalesce(valide, 1) = 1;