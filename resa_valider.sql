SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, 'index.sql?tab=2' AS link WHERE sqlpage.request_method() <> 'POST';

SET avant = (SELECT coalesce(max(id), 0) FROM resa WHERE user_id = $utilisateur AND trajet_id = :id);

-- Contrôle et enregistrement en une seule instruction : deux passagers simultanés ne peuvent pas prendre la même place.
-- Téléphone et courriel viennent du compte, pas du formulaire.
INSERT INTO resa (user_id, trajet_id, places, aire, tel, courriel, validation, infos)
SELECT u.username, t.id, CAST(:places AS INTEGER), CAST(:aire AS INTEGER), u.tel, u.courriel, -1, NULLIF(substr(:infos, 1, 500), '')
FROM trajets t
JOIN user_info u ON u.username = $utilisateur
JOIN arrets ON arrets.trajet_id = t.id AND arrets.aire_id = CAST(:aire AS INTEGER)
WHERE t.id = :id
  AND t.user_id <> $utilisateur
  AND date(t.jour) >= date('now')
  AND CAST(:places AS INTEGER) >= 1
  AND t.places - (SELECT coalesce(sum(r.places), 0) FROM resa r WHERE r.trajet_id = t.id) >= CAST(:places AS INTEGER)
LIMIT 1;

-- Rien n'a été enregistré : places insuffisantes, trajet passé, inconnu ou proposé par la personne elle-même
SELECT 'redirect' AS component, 'index.sql?tab=2&booking=0' AS link
WHERE (SELECT coalesce(max(id), 0) FROM resa WHERE user_id = $utilisateur AND trajet_id = :id) = CAST($avant AS INTEGER);

UPDATE trajets SET reserves = (SELECT coalesce(sum(places), 0) FROM resa WHERE trajet_id = trajets.id) WHERE id = :id;

-- Distance routière de l'aire de montée jusqu'à la destination (API itinéraire IGN /
-- Géoplateforme, service public). Calculée une seule fois ici et stockée sur la réservation ;
-- le bilan la réutilise. Si l'API est indisponible, dist_route_km reste NULL et le bilan
-- retombe sur le calcul à vol d'oiseau puis sur la distance complète du trajet.
SET resa_id = (SELECT max(id) FROM resa WHERE user_id = $utilisateur AND trajet_id = :id);
SET route_p = sqlpage.fetch(
    'https://data.geopf.fr/navigation/itineraire?resource=bdtopo-osrm&profile=car&optimization=fastest&distanceUnit=kilometer&getSteps=false&getBbox=false&geometryFormat=geojson&start='
    || (SELECT covoit_Lon FROM aires WHERE id = CAST(:aire AS INTEGER)) || ','
    || (SELECT covoit_Lat FROM aires WHERE id = CAST(:aire AS INTEGER)) || '&end='
    || (SELECT arr_Lon FROM trajets WHERE id = :id) || ','
    || (SELECT arr_Lat FROM trajets WHERE id = :id));
UPDATE resa SET dist_route_km = ROUND(CAST(json_extract($route_p, '$.distance') AS FLOAT), 1)
WHERE id = CAST($resa_id AS INTEGER)
  AND CAST(json_extract($route_p, '$.distance') AS FLOAT) > 0;

SET result = sqlpage.send_mail(json_object(
    'to', (SELECT courriel FROM user_info JOIN trajets ON user_info.username = trajets.user_id WHERE trajets.id = :id),
    'subject', 'Réservation à confirmer sur BARJACar',
    'body_md', 'Bonjour,' || CHAR(10) || CHAR(10) || '**' || $utilisateur || '** souhaite profiter de l''offre de covoiturage pour **' || (SELECT replace(arrivee, '[', '&#91;') FROM trajets WHERE id = :id) || '** le ' || (SELECT strftime('%d/%m/%Y', jour) FROM trajets WHERE id = :id) || '.' || CHAR(10) || CHAR(10) || 'Vous pouvez lui confirmer et l''avertir en allant sur **[BARJACar](https://covoiturage.barjac-en-lozere.fr)**.'
));

INSERT INTO notifications (user_id, title, message)
SELECT user_id, 'Réservation à confirmer sur BARJACar',
    $utilisateur || ' souhaite profiter de l''offre de covoiturage pour ' || arrivee || ' le ' || strftime('%d/%m/%Y', jour) || coalesce('.' || CHAR(10) || 'Précisions : ' || NULLIF(substr(:infos, 1, 500), ''), '.')
FROM trajets WHERE id = :id;

SELECT 'redirect' AS component, 'index.sql?tab=2&booking=1' AS link;
