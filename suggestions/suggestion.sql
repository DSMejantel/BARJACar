SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


-- Formulaire
SELECT 'form' AS component,
    'Je signale une amélioration à apporter' AS title,
    'idee' as id,
    ''AS validate,
    'teal'           as validate_color;

select  'idee'   as name, 'textarea' as type, 'Mon idée' as label;
    
select 
    'button' as component;
select 
    'suggestion_validation.sql' as link,
    'idee'            as form,
    'teal'          as color,
    'J''envoie ma demande'    as title;

