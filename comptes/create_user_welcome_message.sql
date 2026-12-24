SELECT 'redirect' AS component,
        'signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));

SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


SELECT 'hero' AS component,
     'Validé !' AS title,
   'Pour information,  le nouveau compte '|| $username ||' a bien été créé.' AS description,
   'comptes.sql' AS link,
    'Retour au tableau de bord' AS link_text
WHERE $error IS NULL;

SELECT 'hero' AS component,
    'Erreur !' AS title,
    'Cet identifiant existe déjà, ou un champ est manquant ou non valide.' AS description,
    'comptes_ajout.sql' AS link,
    'Recommencer' AS link_text
WHERE $error IS NOT NULL;
