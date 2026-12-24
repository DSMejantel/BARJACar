
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


-- Étapes
select 
    'steps'  as component,
    TRUE     as counter,
    'teal' as color;
select 
    'Formulaire' as title,
    'forms'             as icon,
    'Données personnelles' as description;
select 
    'Vérification'   as title,
    'eye-check'                 as icon,
    'Confirmer en saisissant le code reçu' as description;
select 
    'Création' as title,
    'Saisie du mot de passe' as description,
    'lock'            as icon;
select 
    'Validation' as title,
    'check'              as icon,
    TRUE                     as active;


--


SELECT 'alert' as component,
    'succes' as icon,
    'green' as color,
     'Validé !' AS title,
   'Votre nouveau compte a bien été créé.' AS description
   WHERE $error IS NULL;
select   
   '/comptes/signin.sql' AS link,
    'Page de connexion' AS title,
   'teal' as color
WHERE $error IS NULL;



SELECT 'alert' as component,
    'alert-circle' as icon,
    'red' as color,
    'Erreur !' AS title,
    CASE $error
        WHEN '1' THEN 'Cet identifiant existe déjà dans la base.'
        WHEN '2' THEN 'Ce courriel existe déjà dans la base.'
        WHEN '4' THEN 'Le mot de passe ne respecte pas les règles demandées.'
        ELSE 'Le code de validation est absent ou expiré.'
    END AS description
WHERE $error IS NOT NULL;
select
    '/comptes/create.sql' AS link,
    'Recommencer' AS title,
    'orange' as color
WHERE $error IS NOT NULL;
