SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;

 UPDATE idees SET validation=(select validation FROM idees WHERE id=$id)*(-1) WHERE id=$id;
 
 
 
 SELECT 'redirect' as component,
 '/comptes/comptes.sql?tab=Suggestions' as link;
