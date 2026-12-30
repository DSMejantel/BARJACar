SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


-- Message si droits insuffisants sur une page
SELECT 'alert' as component,
    'Attention !' as title,
    'Vous ne possédez pas les droits suffisants pour accéder à cette page.' 
    as description_md,
    'alert-circle' as icon,
    'red' as color
WHERE $restriction IS NOT NULL;

-- Coordonnées : fournies par les suggestions, sinon géocodées via la Base Adresse Nationale (service public)
-- Les champs peuvent arriver en POST (:) depuis le formulaire, ou en GET ($) depuis l'aperçu.
SET dgeo = (SELECT sqlpage.fetch('https://api-adresse.data.gouv.fr/search/?limit=1&q=' || sqlpage.url_encode(coalesce(:user_search_D, $user_search_D, ''))) WHERE coalesce(:dep_Lat, $dep_Lat, '') = '');
SET ageo = (SELECT sqlpage.fetch('https://api-adresse.data.gouv.fr/search/?limit=1&q=' || sqlpage.url_encode(coalesce(:user_search_A, $user_search_A, ''))) WHERE coalesce(:arr_Lat, $arr_Lat, '') = '');
SET d_lon = coalesce(nullif(:dep_Lon, ''), nullif($dep_Lon, ''), json_extract($dgeo, '$.features[0].geometry.coordinates[0]'));
SET d_lat = coalesce(nullif(:dep_Lat, ''), nullif($dep_Lat, ''), json_extract($dgeo, '$.features[0].geometry.coordinates[1]'));
SET a_lon = coalesce(nullif(:arr_Lon, ''), nullif($arr_Lon, ''), json_extract($ageo, '$.features[0].geometry.coordinates[0]'));
SET a_lat = coalesce(nullif(:arr_Lat, ''), nullif($arr_Lat, ''), json_extract($ageo, '$.features[0].geometry.coordinates[1]'));

SELECT 'redirect' AS component, 'trajet.sql?erreur=adresse' AS link
WHERE $d_lat IS NULL OR $a_lat IS NULL;

-- Aires proches du trajet (couloir autour du segment départ -> arrivée)
SET marge_km = 0.5;
SET x_couloir = sqlpage.run_sql('aires_couloir.sql', json_object('d_lon', $d_lon, 'd_lat', $d_lat, 'a_lon', $a_lon, 'a_lat', $a_lat, 'marge_km', $marge_km));
SET nb_couloir = (SELECT count(*) FROM aires_proches WHERE d2 <= $marge_km * $marge_km);

-- Étapes
select 
    'steps'  as component,
    TRUE     as counter,
    'teal' as color;
select 'Trajet' as title, 'directions' as icon, 'Départ et arrivée' as description;
select 'Aperçu' as title, 'map-search' as icon, 'Vérification du tracé' as description;
select 'Aller' as title, 'clock' as icon, 'paramètres du ou des trajets' as description, TRUE as active;
select 'Retour' as title, 'history' as icon, 'paramètres du ou des retours' as description;
select 'Validation' as title, 'check' as icon, 'Enregistrement' as description;

-- Formulaire    
select 
    'form' as component,
    'trajet' as id,
    ''  as validate,    
    'square-plus' as icon,
    'teal' as color;


select 'user_search_D' as name, 'Départ' as label, coalesce(:user_search_D, $user_search_D) as value, 'home' as prefix_icon, TRUE as readonly, 4 as width;
select 'user_search_A' as name, 'Arrivée' as label, coalesce(:user_search_A, $user_search_A) as value, 'map-route' as prefix_icon, TRUE as readonly, 4 as width;
SELECT 'hidden' as type, 'dep_Lon' as name, $d_lon as value;
SELECT 'hidden' as type, 'dep_Lat' as name, $d_lat as value;
SELECT 'hidden' as type, 'arr_Lon' as name, $a_lon as value;
SELECT 'hidden' as type, 'arr_Lat' as name, $a_lat as value;

SELECT 'aire[]' AS name, 'Aires sur le trajet' AS label, 'bus-stop' as prefix_icon, TRUE as required, 'Points de rencontre proches du trajet (dont votre point de départ)' as placeholder, 'Les aires proches de votre trajet sont présélectionnées. Retirez celles où vous ne souhaitez pas vous arrêter. Vous pouvez aussi rechercher et ajouter d''autres aires, même hors du trajet.' as description, 'select' AS type, 4 as width, true as multiple, true as dropdown, true as searchable, json_group_array(json_object('label', label, 'value', val, 'selected', sel)) as options
FROM (
  SELECT ord, label, val, sel FROM (
    -- Le point de départ lui-même (utile quand aucune aire n'est proche, typiquement au retour)
    SELECT 0 AS ord, 'Mon point de départ : ' || coalesce(:user_search_D, $user_search_D, '') AS label, 0 AS val,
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

SELECT 'Date' AS label, 'dep_date' AS name, 'date' as type, COALESCE(NULLIF(:dep_date, ''), date('now')) as value, 'calendar-week' as prefix_icon, 4 as width, TRUE as required;
SELECT 'Heure d''arrivée' AS label, 'heure' AS name, 'time' as type, COALESCE(NULLIF(:heure, ''), strftime('%H:%M','now')) as value, 'clock' as prefix_icon, 4 as width, TRUE as required;
SELECT 'places' AS name, 'places' AS label, 'number' AS type, 1 AS step, 1 as min, 4 as max, 'users' as prefix_icon, 4 as width, COALESCE(:places, 1) as value, TRUE as required;

SELECT 'select' as type, 'recurrence' as name, 'Rythme de récurrence' as label, 'calendar-repeat' as prefix_icon, 6 as width, json_array(
    json_object('label', 'Trajet ponctuel (une seule fois)', 'value', 'none'),
    json_object('label', 'Tous les jours (jusqu''au Dimanche)', 'value', 'daily'),
    json_object('label', 'Jours ouvrés (jusqu''au Vendredi)', 'value', 'weekdays'),
    json_object('label', 'Ce jour chaque semaine', 'value', 'weekly')
) as options, COALESCE(:recurrence, 'none') as value;

-- Sélection de la durée en semaines 
SELECT 'select' as type, 'duree_semaine' as name, 'Période' as label, 'reload' as prefix_icon, 'semaine(s)' as suffix, 6 as width, json_array(
    json_object('label', '0', 'value', '0'),
    json_object('label', '1', 'value', '1'),
    json_object('label', '2', 'value', '2'),
    json_object('label', '3', 'value', '3'),
    json_object('label', '4', 'value', '4')
) as options, COALESCE(:duree_semaine, '0') as value;

select 'switch' as type,  'Prévoir le retour' as label, 'cocher pour un aller-retour' as description, 'retour' as name, (CAST(coalesce(:retour, '0') AS INTEGER) = 1) as checked, 1 as value, 6 as width;

select 'switch' as type, 'Proposer aussi comme une demande' as label, 'Cocher pour publier ce trajet comme un besoin recherché' as description, 'publier_besoin' as name, (CAST(coalesce(:publier_besoin, '0') AS INTEGER) = 1) as checked, 1 as value, 6 as width;

SELECT 'infos' as name, 'message' as prefix_icon, 'Précisions' as label, 12 as width, COALESCE(:infos, '') as value;
  
select 
    'button' as component,
    'sm'     as size,
    'pill'   as shape,
    'center' as justify;
select 
    'trajet_3.sql' as link,
    'trajet'         as form,
    'teal'      as color,
    'arrow-right' as icon,
    'Continuer'         as title;



