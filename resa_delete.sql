SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
-- Réservé au propriétaire
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component, '/index.sql?restriction' AS link
WHERE NOT EXISTS (SELECT 1 FROM resa WHERE id = $delete_id AND trajet_id = $trajet_id AND user_id = $utilisateur);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

        
SELECT 'alert' as component,
    'Annulation de réservation' as title,
    'Le ' || strftime('%d/%m', jour) || ' à ' || strftime('%Hh%M', heure) || ' pour **' || replace(TRIM(arrivee), '[', '&#91;') || '** depuis ' || replace(depart, '[', '&#91;') || ' avec ' || replace(coalesce(user_id, ''), '[', '&#91;') as description_md,
    'alert-circle' as icon,
    'orange' as color
    FROM trajets WHERE id = $trajet_id;

SELECT 'form' as component, 'resa_delete_update.sql' as action, 'Je confirme l''annulation' as validate, 'red' as validate_color;
SELECT 'hidden' as type, 'delete_id' as name, $delete_id as value;
SELECT 'button' as component;
SELECT 'Je ne change rien' as title, '/index.sql?tab=3&stab=2' as link, 'orange' as color;
