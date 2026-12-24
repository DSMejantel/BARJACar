--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


-- Formulaire
SELECT 'form' AS component,
    'Je renseigne mon adresse de courriel' AS title,
'create_validation.sql' AS action,
    'Je demande un nouveau code d''activation' AS validate,
    'teal'           as validate_color;

SELECT 'mail' AS name, 'Adresse de courriel' as label, 6 as width, TRUE as required;


