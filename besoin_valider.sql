SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, 'besoin.sql?erreur=1' AS link
WHERE sqlpage.request_method() <> 'POST' OR trim(coalesce(:besoin, '')) = ''
   OR date(:dep_date) IS NULL OR date(:dep_date) < date('now') OR strftime('%H:%M', :heure) IS NULL;

-- Coordonnées : suggestions, sinon géocodage via la Base Adresse Nationale (service public)
SET geo = (SELECT sqlpage.fetch('https://api-adresse.data.gouv.fr/search/?limit=1&q=' || sqlpage.url_encode(:besoin)) WHERE coalesce(:besoin_Lat, '') = '');
SET b_lon = coalesce(nullif(:besoin_Lon, ''), json_extract($geo, '$.features[0].geometry.coordinates[0]'));
SET b_lat = coalesce(nullif(:besoin_Lat, ''), json_extract($geo, '$.features[0].geometry.coordinates[1]'));

SELECT 'redirect' AS component, 'besoin.sql?erreur=adresse' AS link WHERE $b_lat IS NULL;

INSERT INTO besoins (besoin, besoin_Lon, besoin_Lat, user_id, courriel, jour, heure, precisions)
SELECT substr(:besoin, 1, 200), $b_lon, $b_lat, username, courriel, date(:dep_date), :heure, substr(:infos, 1, 500)
FROM user_info WHERE username = $utilisateur;

SELECT 'redirect' AS component, 'index.sql?validation=2&tab=4' AS link;
