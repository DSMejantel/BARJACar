SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
 
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


-- Formulaire
SELECT 'form' AS component,
    'Je demande un nouveau point de covoiturage' AS title,
    'aire' as id,
    ''AS validate,
    'teal'           as validate_color;

select  'aire'   as name, 'textarea' as type, 'Localisation et description' as label;
    
select 
    'button' as component;
select 
    'demande_validation.sql' as link,
    'aire'            as form,
    'teal'          as color,
    'J''envoie ma demande'    as title;

