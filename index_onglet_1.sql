-- Page aussi accessible directement : le groupe est relu dans la session, jamais dans l'URL
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);

-- Nombre de destinations à venir dans le rayon de 2 km (pour l'alerte)
SET nb_proches = (SELECT COUNT(*) FROM (
  SELECT 1 FROM trajets
  WHERE datetime(date(jour)) > datetime(date('now', '-1 day'))
    AND coalesce($c_lat, '') <> '' AND arr_Lat IS NOT NULL
    AND sqrt(
         ((arr_Lat - $c_lat)*110.57) * ((arr_Lat - $c_lat)*110.57)
         + ((arr_Lon - $c_lon)*111.32*cos((arr_Lat + $c_lat)/2*0.0174532925)) * ((arr_Lon - $c_lon)*111.32*cos((arr_Lat + $c_lat)/2*0.0174532925))
       ) <= 2
  GROUP BY arr_Lat, arr_Lon));

-- Tracé du cercle de rayon 2 km (geojson) autour du point recherché
SET cercle = (WITH RECURSIVE ang(i) AS (SELECT 0 UNION ALL SELECT i+1 FROM ang WHERE i < 36)
  SELECT '{"type":"LineString","coordinates":[' || group_concat(
      '[' || round($c_lon + (2.0/(111.32*cos($c_lat*0.0174532925)))*sin(i*10*0.0174532925), 6)
          || ',' || round($c_lat + (2.0/110.57)*cos(i*10*0.0174532925), 6) || ']', ',') || ']}'
  FROM ang);

------------------------------------------------
--- Carte pour non-connectés ---
------------------------------------------------
-- Recherche par adresse (BAN) : composant form (converti en GET par carte_rechercher.sql), sur une ligne via la classe carte-recherche
SELECT 'form' AS component, '/carte_rechercher.sql' AS action, 'Rechercher' AS validate, 'teal' AS validate_color, 'carte-recherche' AS class WHERE $group_id=0;
SELECT 'hidden' AS type, 'c_lat' AS name, coalesce($c_lat, '') AS value WHERE $group_id=0;
SELECT 'hidden' AS type, 'c_lon' AS name, coalesce($c_lon, '') AS value WHERE $group_id=0;
SELECT 'text' AS type, 'user_search_C' AS name, 'Chercher une destination (adresse)' AS label, coalesce($user_search_C, '') AS value, 'Adresse (rue ou lieu-dit), Ville (Code postal, commune)' AS placeholder, 'map-pin' AS prefix_icon WHERE $group_id=0;
SELECT 'button' AS component WHERE $group_id=0 AND coalesce($c_lat, '') <> '';
SELECT 'Effacer la recherche' AS title, '/index.sql?tab=1' AS link, 'x' AS icon, 'teal' AS outline WHERE $group_id=0 AND coalesce($c_lat, '') <> '';
SELECT 'alert' AS component, 'teal' AS color, 'map-pin' AS icon, TRUE AS dismissible,
  'Zone de 2 km autour de « ' || coalesce($user_search_C, 'ce point') || ' »' AS title,
  CAST(coalesce($nb_proches, 0) AS INTEGER) || ' destination(s) à venir dans ce rayon — toutes les destinations restent affichées sur la carte.' AS description
WHERE $group_id=0 AND coalesce($c_lat, '') <> '';

SELECT 'map' AS component,
  'Les trajets à venir' AS title,
  coalesce(NULLIF($c_lon, ''), '3.410306') AS longitude,
  coalesce(NULLIF($c_lat, ''), '44.502909') AS latitude,
  CASE WHEN coalesce($c_lat, '') <> '' THEN 13 ELSE 11 END AS zoom WHERE $group_id=0;

-- Cercle de 2 km + repère (par défaut) du point recherché, si une recherche est active
SELECT 'Zone de 2 km' AS title, 'teal' AS color, JSON($cercle) AS geojson WHERE $group_id=0 AND coalesce($c_lat,'')<>'';
SELECT 'Votre recherche' AS title, $c_lat AS latitude, $c_lon AS longitude WHERE $group_id=0 AND coalesce($c_lat,'')<>'';

SELECT arrivee AS title,
  'car' AS icon,
  CASE WHEN (SUM(places)-SUM(reserves))=0 THEN 'red' ELSE 'green' END AS color,
  arr_Lat AS latitude,
  arr_Lon AS longitude,
CASE
  WHEN (SUM(places) - SUM(reserves)) <= 0 THEN
    COUNT(DISTINCT id) || CASE WHEN COUNT(DISTINCT id) > 1 THEN ' trajets' ELSE ' trajet' END
    || ' : 0 plus de place disponible '
  WHEN (SUM(places) - SUM(reserves)) = 1 THEN
    COUNT(DISTINCT id) || CASE WHEN COUNT(DISTINCT id) > 1 THEN ' trajets' ELSE ' trajet' END
    || ' pour 1 place proposée '
  ELSE
    COUNT(DISTINCT id) || CASE WHEN COUNT(DISTINCT id) > 1 THEN ' trajets' ELSE ' trajet' END
    || ' pour ' || (SUM(places) - SUM(reserves)) || ' places proposées '
END || '[![](/icons/eye-search.svg)](/index.sql?tab=2&recherche=' || replace(replace(replace(replace(replace(replace(replace(replace(replace(arrivee, '%', '%25'), '&', '%26'), '#', '%23'), '+', '%2B'), ' ', '%20'), '(', '%28'), ')', '%29'), '[', '%5B'), '"', '%22') || ' "je visualise les trajets")' AS description_md,
  '/index.sql?tab=2&recherche='||replace(replace(replace(replace(replace(replace(replace(replace(replace(arrivee, '%', '%25'), '&', '%26'), '#', '%23'), '+', '%2B'), ' ', '%20'), '(', '%28'), ')', '%29'), '[', '%5B'), '"', '%22') AS link
FROM trajets WHERE datetime(date(jour))>datetime(date('now', '-1 day')) and $group_id=0
GROUP BY arr_Lat, arr_Lon;

----------------------------------------------
--- Tableau de bord utilisateurs connectés ---
----------------------------------------------
SELECT
    'button' AS component,
    'sm'     AS size,
    'pill'   AS shape WHERE $group_id>0;
SELECT
    'Je propose un trajet' AS title,
    'trajet.sql' AS link,
    'circle-plus' AS icon,
    'teal' AS outline WHERE $group_id>0;
SELECT
    'Préférences' AS title,
    'map-star' AS icon,
    '/comptes/user.sql?tab=Mes préférences' AS link,
    'teal' AS color WHERE $group_id>0;

-- Recherche par adresse (BAN), SOUS les boutons Proposer / Préférences
SELECT 'form' AS component, '/carte_rechercher.sql' AS action, 'Rechercher' AS validate, 'teal' AS validate_color, 'carte-recherche' AS class WHERE $group_id>0;
SELECT 'hidden' AS type, 'c_lat' AS name, coalesce($c_lat, '') AS value WHERE $group_id>0;
SELECT 'hidden' AS type, 'c_lon' AS name, coalesce($c_lon, '') AS value WHERE $group_id>0;
SELECT 'text' AS type, 'user_search_C' AS name, 'Chercher une destination (adresse)' AS label, coalesce($user_search_C, '') AS value, 'Adresse (rue ou lieu-dit), Ville (Code postal, commune)' AS placeholder, 'map-pin' AS prefix_icon WHERE $group_id>0;
SELECT 'button' AS component WHERE $group_id>0 AND coalesce($c_lat, '') <> '';
SELECT 'Effacer la recherche' AS title, '/index.sql?tab=1' AS link, 'x' AS icon, 'teal' AS outline WHERE $group_id>0 AND coalesce($c_lat, '') <> '';
SELECT 'alert' AS component, 'teal' AS color, 'map-pin' AS icon, TRUE AS dismissible,
  'Zone de 2 km autour de « ' || coalesce($user_search_C, 'ce point') || ' »' AS title,
  CAST(coalesce($nb_proches, 0) AS INTEGER) || ' destination(s) à venir dans ce rayon — toutes les destinations restent affichées sur la carte.' AS description
WHERE $group_id>0 AND coalesce($c_lat, '') <> '';

-- Cartes des destinations
SELECT 'map' AS component,
  'Les trajets à venir' AS title,
  coalesce(NULLIF($c_lon, ''), '3.410306') AS longitude,
  coalesce(NULLIF($c_lat, ''), '44.502909') AS latitude,
  CASE WHEN coalesce($c_lat, '') <> '' THEN 13 ELSE 11 END AS zoom WHERE $group_id>0;

-- Cercle de 2 km + repère (par défaut) du point recherché, si une recherche est active
SELECT 'Zone de 2 km' AS title, 'teal' AS color, JSON($cercle) AS geojson WHERE $group_id>0 AND coalesce($c_lat,'')<>'';
SELECT 'Votre recherche' AS title, $c_lat AS latitude, $c_lon AS longitude WHERE $group_id>0 AND coalesce($c_lat,'')<>'';

SELECT arrivee AS title,
  'car' AS icon,
  CASE WHEN (SUM(places)-SUM(reserves))=0 THEN 'red' ELSE 'teal' END AS color,
  arr_Lat AS latitude,
  arr_Lon AS longitude,
CASE
  WHEN (SUM(places) - SUM(reserves)) <= 0 THEN
    COUNT(DISTINCT id) || CASE WHEN COUNT(DISTINCT id) > 1 THEN ' trajets' ELSE ' trajet' END
    || ' : 0 plus de place disponible '
  WHEN (SUM(places) - SUM(reserves)) = 1 THEN
    COUNT(DISTINCT id) || CASE WHEN COUNT(DISTINCT id) > 1 THEN ' trajets' ELSE ' trajet' END
    || ' pour 1 place proposée '
  ELSE
    COUNT(DISTINCT id) || CASE WHEN COUNT(DISTINCT id) > 1 THEN ' trajets' ELSE ' trajet' END
    || ' pour ' || (SUM(places) - SUM(reserves)) || ' places proposées '
END || '[![](/icons/eye-search.svg)](/index.sql?tab=2&recherche=' || replace(replace(replace(replace(replace(replace(replace(replace(replace(arrivee, '%', '%25'), '&', '%26'), '#', '%23'), '+', '%2B'), ' ', '%20'), '(', '%28'), ')', '%29'), '[', '%5B'), '"', '%22') || ' "je visualise les trajets")' AS description_md,
  '/index.sql?tab=2&recherche='||replace(replace(replace(replace(replace(replace(replace(replace(replace(arrivee, '%', '%25'), '&', '%26'), '#', '%23'), '+', '%2B'), ' ', '%20'), '(', '%28'), ')', '%29'), '[', '%5B'), '"', '%22') AS link
FROM trajets WHERE datetime(date(jour))>datetime(date('now', '-1 day')) and $group_id>0
GROUP BY arr_Lat, arr_Lon;

-- Liste
SELECT
    'toast' AS component,
    'help1' AS id,
    'help1' AS trigger,
    'Aide' AS title,
    'Tu peux utiliser la barre de recherche pour trouver une destination. Clique sur ![](/icons/hand-click.svg) pour réserver' AS description_md,
    'help' AS icon,
    'teal' AS color,
    0 AS duration,
    TRUE AS dismissible
WHERE $group_id>0;
