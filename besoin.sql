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

SELECT 'alert' as component, 'Attention' as title, 'alert-circle' as icon, 'red' as color,
    CASE $erreur WHEN 'adresse' THEN 'Cette destination n''a pas été reconnue. Précisez-la (commune, code postal).'
                 ELSE 'La demande n''a pas été enregistrée : vérifiez la destination, la date et l''heure.' END as description
WHERE $erreur IS NOT NULL;

-- Nouveau besoin   
select 
    'divider' as component,
    'Je demande une destination'   as contents
    WHERE $tab=1;
      
SELECT 
    'form' as component,
    'besoin_valider.sql' as action,
    'besoin' as id,
    ''  as validate;
select 'besoin' as name, 'Destination' as label, 'Je saisis le nom de la commune' as placeholder, 4 as width, TRUE as required; 
SELECT 'hidden' as type, 'besoin_Lon' as name, '' as value;
SELECT 'hidden' as type, 'besoin_Lat' as name, '' as value;
SELECT 'Date' AS label, 'dep_date' AS name, 'date' as type, (select date('now')) as value, 4 as width, TRUE as required; 
SELECT 'Heure d''arrivée' AS label, 'heure' AS name, 'time' as type, strftime('%H:%M','now') as value, 4 as width, TRUE as required; 
SELECT 'infos' as name, 'Précisions' as label, 12 as width;
   
select 
    'button' as component,
    'center' as justify;    
select 
    'besoin' as form,
    'besoin_valider.sql' as link,
    'orange'    as outline,
    'world' as icon,
    'J''enregistre ma demande'  as title; 



