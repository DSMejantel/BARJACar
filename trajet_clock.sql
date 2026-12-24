SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
-- Réservé au propriétaire
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component, '/index.sql?restriction' AS link
WHERE NOT EXISTS (SELECT 1 FROM trajets WHERE id = $id AND user_id = $utilisateur AND coalesce(reserves, 0) = 0);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

        
SELECT 'alert' as component,
    'Modification de l''heure' as title,
    'Pour le ' || strftime('%d/%m', jour) || ' initialement à ' || strftime('%Hh%M', heure) || ' pour **' || replace(TRIM(arrivee), '[', '&#91;') || '** depuis ' || replace(depart, '[', '&#91;') as description_md,
    'alert-circle' as icon,
    'orange' as color
    FROM trajets WHERE id = $id;

SELECT 
    'form' as component,
    'horaire' as id,
    '' AS validate,
    'clock-code' as icon,
    'teal' as color;
SELECT 'Heure d''arrivée' AS label, 'heure' AS name, 'time' as type, strftime('%H:%M', heure) as value, 4 as width, TRUE as required FROM trajets WHERE id = $id;
SELECT 'hidden' as type, 'trajet_id' as name, $id as value;
 select 
    'button' as component,
    'sm'     as size,
    'pill'   as shape,
    'center' as justify;
select 
    'horaire'         as form,
    'arrow-back-up' as icon,
    '/index.sql?tab=3&stab=1'       as link,
    'Je ne change rien' as title,
    'orange'    as color;    
select 
    'horaire'  as form,
    'clock-code' as icon,
    'trajet_clock_update.sql' as link,
    'Je confirme le changement' as title,
    'teal'    as color;


    

