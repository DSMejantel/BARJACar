SELECT 'redirect' AS component,
        'signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;

    -- Mettre à jour le compte modifié dans la base
DELETE FROM login_session WHERE TRIM(username)=$id and :nom is not null;

UPDATE user_info SET nom=:nom, prenom=:prenom, tel=:tel, courriel=:courriel, groupe=:groupe WHERE TRIM(username)=$id and :nom is not null
 RETURNING
   'redirect' AS component,
   'comptes.sql' as link;

