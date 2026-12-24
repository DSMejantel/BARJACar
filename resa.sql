SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
-- Trajet inconnu, passé, complet, ou proposé par la personne elle-même
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component, '/index.sql?tab=2&booking=0' AS link
WHERE NOT EXISTS (SELECT 1 FROM trajets WHERE id = $id AND date(jour) >= date('now') AND places > coalesce(reserves, 0) AND user_id <> $utilisateur);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


select 
    'alert'   as component,
    'Réservation pour le '||(SELECT journee FROM semainier WHERE position= strftime('%w',jour))||CHAR(10)||CHAR(10)||strftime('%d',jour)||' '||(SELECT mois FROM calendrier WHERE position= strftime('%m',jour))||CHAR(10)||CHAR(10)||strftime('%Hh%M',heure) as title,
    'Conducteur : '||replace(coalesce(user_id, ''), '[', '&#91;')||CHAR(10)||CHAR(10)||'Informations : '||coalesce(replace(infos, '[', '&#91;'),'pas de remarques') as description_md,
    'car'   as icon,
    'teal'   as color
         FROM trajets WHERE trajets.id=$id;

select 
    'steps' as component,
    'teal' as color,
        TRUE     as counter;
select 
     depart as title
     FROM trajets WHERE trajets.id=$id;
select 
     group_concat(covoit) as title
     FROM trajets JOIN arrets on trajets.id=arrets.trajet_id JOIN aires on aires.id=arrets.aire_id WHERE trajets.id=$id;
select 
    arrivee as title,
    TRUE      as active
    FROM trajets WHERE trajets.id=$id;

-- Carte du trajet
SELECT 'dynamic' AS component, sqlpage.run_sql('_carte_trajet.sql', json_object('id', $id)) AS properties;

SELECT 
    'form' as component,
    'Valider'  as validate,
    'resa_valider.sql' as action,    
    'user-plus' as icon,
    'teal' as color;
select 'hidden' as type, 'id' as name, $id as value;
SELECT 'places' AS name, 'Places demandées' AS label, 'number' AS type, 4 as width, (SELECT places-coalesce(reserves,0) FROM trajets WHERE id=$id) as max, 1 as min, 1 as value;
SELECT 'aire' AS name, 'Aire de covoiturage' AS label, TRUE as required, 'select' AS type, 8 as width, json_group_array(json_object("label" , covoit, "value", id )) as options FROM (select * FROM aires JOIN arrets on aires.id=arrets.aire_id WHERE arrets.trajet_id=$id GROUP BY id ORDER BY covoit ASC);
SELECT 'infos' as name, 'Précisions' as label, 12 as width;
