 SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
SET courriel_utilisateur = (SELECT courriel FROM user_info WHERE username = $utilisateur);

-- Contrôle de la saisie côté serveur
SELECT 'redirect' AS component, 'trajet.sql?erreur=1' AS link
WHERE sqlpage.request_method() <> 'POST'
   OR date(:dep_date) IS NULL OR date(:dep_date) < date('now') OR date(:dep_date) > date('now', '+1 year')
   OR strftime('%H:%M', :heure) IS NULL
   OR CAST(coalesce(:places, '0') AS INTEGER) NOT BETWEEN 1 AND 4
   OR CAST(coalesce(:duree_semaine, '0') AS INTEGER) NOT BETWEEN 0 AND 4
   OR trim(coalesce(:user_search_D, '')) = '' OR trim(coalesce(:user_search_A, '')) = ''
   OR json_valid(coalesce(:aire, '[]')) = 0;

SET dernier_id = (SELECT coalesce(max(id), 0) FROM trajets);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties where :retour=1;

   
-- Mise à jour des tables et enregistrement
-- Insertion multi-trajets avec prise en compte du trajet ponctuel prioritaire
INSERT INTO trajets (user_id, jour, heure, depart, arrivee, places, reserves, dep_Lon, dep_Lat, arr_Lon, arr_Lat, infos)
WITH RECURSIVE dates(d) AS (
    SELECT date(:dep_date)
    UNION ALL
    SELECT date(d, '+1 day')
    FROM dates
    WHERE 
        CASE 
            WHEN :recurrence = 'none' OR :duree_semaine = '0' THEN 0
            ELSE d < date(:dep_date, '+' || (CAST(:duree_semaine AS INTEGER) * 7) || ' day')
        END
)
SELECT 
    $utilisateur as user_id,
    d as jour,
    :heure as heure,
    substr(:user_search_D, 1, 200) as depart,
    substr(:user_search_A, 1, 200) as arrivee,
    CAST(:places AS INTEGER) as places,
    0 as reserves,
    :dep_Lon as dep_Lon,
    :dep_Lat as dep_Lat,
    :arr_Lon as arr_Lon,
    :arr_Lat as arr_Lat,
    NULLIF(substr(:infos, 1, 500),'') as infos
FROM dates
WHERE 
    CASE 
        WHEN :recurrence = 'none' OR :duree_semaine = '0' THEN d = date(:dep_date)
        WHEN :recurrence = 'daily' THEN 1
        WHEN :recurrence = 'weekdays' THEN strftime('%w', d) BETWEEN '1' AND '5'
        WHEN :recurrence = 'weekly' THEN strftime('%w', d) = strftime('%w', :dep_date)
        ELSE d = date(:dep_date)
    END;

-- Association des aires aux seuls trajets qui viennent d'être créés
INSERT INTO arrets(trajet_id, aire_id)
SELECT DISTINCT t.id, aires.id
FROM trajets t
CROSS JOIN json_each(coalesce(:aire, '[]')) a
JOIN aires ON aires.id = CAST(a.value AS INTEGER)
WHERE t.user_id = $utilisateur AND t.id > CAST($dernier_id AS INTEGER);

-- Option "Mon point de départ" : aire privée créée à la demande (hors listes publiques et admin)
INSERT INTO aires (covoit, covoit_Lon, covoit_Lat, prive)
SELECT substr(:user_search_D, 1, 200), CAST(:dep_Lon AS DECIMAL), CAST(:dep_Lat AS DECIMAL), 1
WHERE EXISTS (SELECT 1 FROM json_each(coalesce(:aire, '[]')) WHERE CAST(value AS INTEGER) = 0)
  AND CAST(:dep_Lat AS DECIMAL) IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM aires WHERE prive = 1 AND covoit = substr(:user_search_D, 1, 200)
        AND covoit_Lon = CAST(:dep_Lon AS DECIMAL) AND covoit_Lat = CAST(:dep_Lat AS DECIMAL));

INSERT INTO arrets(trajet_id, aire_id)
SELECT DISTINCT t.id, (SELECT id FROM aires WHERE prive = 1 AND covoit = substr(:user_search_D, 1, 200)
        AND covoit_Lon = CAST(:dep_Lon AS DECIMAL) AND covoit_Lat = CAST(:dep_Lat AS DECIMAL) LIMIT 1)
FROM trajets t
WHERE t.user_id = $utilisateur AND t.id > CAST($dernier_id AS INTEGER)
  AND EXISTS (SELECT 1 FROM json_each(coalesce(:aire, '[]')) WHERE CAST(value AS INTEGER) = 0);

-- Distance réelle par la route via l'API itinéraire de la Géoplateforme (IGN, service public).
-- En cas d'indisponibilité, distance_km reste NULL et le repli Haversine d'index_onglet_7 prend le relais.
SET route = sqlpage.fetch('https://data.geopf.fr/navigation/itineraire?resource=bdtopo-osrm&profile=car&optimization=fastest&distanceUnit=kilometer&getSteps=false&getBbox=false&geometryFormat=geojson&start=' || :dep_Lon || ',' || :dep_Lat || '&end=' || :arr_Lon || ',' || :arr_Lat);
SET dist_route = CAST(json_extract($route, '$.distance') AS FLOAT);
UPDATE trajets SET distance_km = ROUND($dist_route, 1)
WHERE user_id = $utilisateur AND id > CAST($dernier_id AS INTEGER) AND $dist_route IS NOT NULL AND $dist_route > 0;

-- Tracé routier mémorisé pour l'affichage sur la carte
UPDATE trajets SET geojson = json_extract($route, '$.geometry')
WHERE user_id = $utilisateur AND id > CAST($dernier_id AS INTEGER) AND json_extract($route, '$.geometry') IS NOT NULL;

-- Insertion conditionnelle dans la table 'besoins' si l'utilisateur a activé le switch
INSERT INTO besoins (besoin, besoin_Lon, besoin_Lat, user_id, courriel, jour, heure, precisions)
WITH RECURSIVE dates(d) AS (
    SELECT date(:dep_date)
    UNION ALL
    SELECT date(d, '+1 day')
    FROM dates
    WHERE 
        CASE 
            WHEN :recurrence = 'none' OR :duree_semaine = '0' THEN 0
            ELSE d < date(:dep_date, '+' || (CAST(:duree_semaine AS INTEGER) * 7) || ' day')
        END
)
SELECT 
    :user_search_A as besoin,
    :arr_Lon as besoin_Lon,
    :arr_Lat as besoin_Lat,
    $utilisateur as user_id,
    $courriel_utilisateur as courriel,
    d as jour,
    :heure as heure,
    NULLIF(substr(:infos, 1, 500),'') as precisions
FROM dates
WHERE 
    CAST(COALESCE(:publier_besoin, '0') AS TEXT) IN ('1', 'on', 'true')
    AND CASE 
        WHEN :recurrence = 'none' OR :duree_semaine = '0' THEN d = date(:dep_date)
        WHEN :recurrence = 'daily' THEN 1
        WHEN :recurrence = 'weekdays' THEN strftime('%w', d) BETWEEN '1' AND '5'
        WHEN :recurrence = 'weekly' THEN strftime('%w', d) = strftime('%w', :dep_date)
        ELSE d = date(:dep_date)
    END;


-- Exécution muette des envois de mail (via le fichier secondaire)
SET mail_results = sqlpage.run_sql('envoi_alerte.sql'); 

-- Redirection vers la confirmation, avec l'identifiant d'un trajet créé (pour la carte)
SET nouveau_id = (SELECT min(id) FROM trajets WHERE user_id = $utilisateur AND id > CAST($dernier_id AS INTEGER));
    select 'redirect' AS component,
    'trajet_4.sql?id=' || coalesce($nouveau_id, '') AS link WHERE COALESCE(CAST(:retour AS INTEGER), 0) != 1;
    
-- Étapes
select 
    'steps'  as component,
    TRUE     as counter,
    'teal' as color;
select 'Trajet' as title, 'directions' as icon, 'Départ et arrivée' as description;
select 'Aperçu' as title, 'map-search' as icon, 'Vérification du tracé' as description;
select 'Aller' as title, 'clock' as icon, 'paramètres du ou des trajets' as description;
select 'Retour' as title, 'history' as icon, 'paramètres du ou des retours' as description, TRUE as active;
select 'Validation' as title, 'check' as icon, 'Enregistrement' as description;



select 
    'form' as component,
    'Trajet de retour' as title,
    'trajet' as id,
    '' AS validate,
    'checks' as icon,
    'teal' as color;
select 'hidden' as type, 'retour' as name, 0 as value;
SELECT 'hidden' as type, 'publier_besoin' as name, :publier_besoin as value;
select 'user_search_D' as name, 'Départ' as label, :user_search_A as value, 'home' as prefix_icon, TRUE as required, 4 as width;
select 'user_search_A' as name, 'Arrivée' as label, :user_search_D as value, 'map-route' as prefix_icon, TRUE as required, 4 as width;
SELECT 'hidden' as type, 'dep_Lon' as name, :arr_Lon as value;
SELECT 'hidden' as type, 'dep_Lat' as name, :arr_Lat as value;
SELECT 'hidden' as type, 'arr_Lon' as name, :dep_Lon as value;
SELECT 'hidden' as type, 'arr_Lat' as name, :dep_Lat as value;

-- Aires proches du trajet retour (même segment que l'aller)
SET marge_km = 0.5;
SET x_couloir = sqlpage.run_sql('aires_couloir.sql', json_object('d_lon', :dep_Lon, 'd_lat', :dep_Lat, 'a_lon', :arr_Lon, 'a_lat', :arr_Lat, 'marge_km', $marge_km));
SET nb_couloir = (SELECT count(*) FROM aires_proches WHERE d2 <= $marge_km * $marge_km);

SELECT 'select' AS type, 'aire[]' AS name, 'Aires sur le trajet' AS label, TRUE as required, 'Points de rencontre proches du trajet (dont votre point de départ)' as placeholder, 'Les aires proches de votre trajet sont présélectionnées. Retirez celles où vous ne souhaitez pas vous arrêter. Vous pouvez aussi rechercher et ajouter d''autres aires, même hors du trajet.' as description, 'bus-stop' as prefix_icon, 4 as width, true as multiple, true as dropdown, true as searchable, json_group_array(json_object('label', label, 'value', val, 'selected', sel)) as options
FROM (
  SELECT ord, label, val, sel FROM (
    -- Le point de départ lui-même (utile quand aucune aire n'est proche, typiquement au retour)
    SELECT 0 AS ord, 'Mon point de départ : ' || :user_search_A AS label, 0 AS val,
           (0 IN (SELECT CAST(value AS INTEGER) FROM json_each(COALESCE(NULLIF(:aire, ''), '[]')))) AS sel
    UNION ALL
    -- Toutes les aires publiques : les proches du couloir sont présélectionnées, les autres
    -- restent proposées (recherchables) pour permettre d'en ajouter hors du trajet.
    SELECT 1 AS ord, covoit AS label, id AS val,
           CASE WHEN COALESCE(NULLIF(:aire, ''), '') <> ''
                     THEN (id IN (SELECT CAST(value AS INTEGER) FROM json_each(COALESCE(NULLIF(:aire, ''), '[]'))))
                WHEN d2 <= $marge_km * $marge_km THEN 1
                ELSE 0 END AS sel
    FROM aires_proches
  ) ORDER BY ord, (CASE WHEN sel THEN 0 ELSE 1 END), label
);

SELECT 'hidden' as type, 'recurrence' as name, :recurrence as value;
SELECT 'hidden' as type, 'duree_semaine' as name, :duree_semaine as value;


SELECT 'Date' AS label, 'dep_date' AS name, 'date' as type, (select date(:dep_date)) as value, 4 as width, 'calendar-week' as prefix_icon, TRUE as required;
SELECT 'Heure d''arrivée' AS label, 'heure' AS name, 'time' as type, 4 as width, 'clock' as prefix_icon, TRUE as required;
SELECT 'places' AS name, 'places' AS label, 'users' as prefix_icon, 'number' AS type, 1 AS step, 1 as min, 4 as max, 4 as width, :places as value, TRUE as required;



SELECT 'infos' as name, 'message' as prefix_icon, 'Précisions' as label, 12 as width;
  
 select 
    'button' as component,
    'sm'     as size,
    'pill'   as shape,
    'center' as justify;

select 
    'trajet_3.sql' as link,
    'trajet'         as form,
    'teal'      as color,
    'checks' as icon,
    'Je valide'         as title; 
    

