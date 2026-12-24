--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;



-- Formulaire
SELECT 'form' AS component,
    'Je renseigne mon nom d''utilisateur' AS title,
    'mdp' as id,
    --'create_validation.sql' AS action,
    --'Je demande un nouveau code d''activation' AS validate,
    ''AS validate,
    'teal'           as validate_color;

SELECT 'username' AS name, 'Identifiant' as label, 4 as width;

select 
    'button' as component;
select 
    'create_validation.sql' as link,
    'mdp'            as form,
    'teal'          as color,
    'Je demande un nouveau code d''activation'    as title;
select 
    'create_mdp2.sql' as link,
    'mdp'            as form,
    'teal'          as color,
    'Je veux essayer avec mon adresse de courriel'    as title;
