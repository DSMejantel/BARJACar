
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'alert' as component,
    'Mot de passe changé !' as title,
    'Votre mot de passe a bien été changé. Tous vos appareils ont été déconnectés.' as description,
    'check' as icon,
    'green' as color;
select '/comptes/signin.sql' as link, 'Page de connexion' as title, 'teal' as color;
