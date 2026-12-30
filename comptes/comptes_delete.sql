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


SELECT 
    'alert' as component,
    'Alerte' as title,
        'red' as color,
  'Ce compte va être supprimé. Toute suppression est définitive !' 
 as description;
      
-- Compte concerné
SELECT 'table' as component, 'pas de données pour le moment' as empty_description;
SELECT nom AS Nom, prenom AS Prénom, username AS Identifiant, permissions.groupes as Permissions
FROM user_info JOIN permissions on user_info.groupe=permissions.groupes_id WHERE username=$id AND groupe<4;

SELECT 'form' as component, 'comptes_delete_confirm.sql' as action, 'Supprimer définitivement' as validate, 'red' as validate_color;
SELECT 'hidden' as type, 'id' as name, $id as value;

SELECT 'button' as component;
SELECT 'Retour à la liste' as title, 'comptes.sql' as link, 'secondary' as outline;
