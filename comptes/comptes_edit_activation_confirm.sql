SELECT 'redirect' AS component,
        'signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;
        
 -- Code trop court : on ne modifie rien et on revient avec un message
SELECT 'redirect' AS component,
        'comptes_edit_activation.sql?id='|| $id ||'&court' AS link
 WHERE length(:code) < 16;

 -- Supprime le mot de passe (code valide uniquement)
UPDATE user_info set password_hash = NULL WHERE username=$id and length(:code) >= 16;
DELETE FROM login_session WHERE username=$id and length(:code) >= 16;


   -- Mettre à jour le compte modifié dans la base avec un code d'activation
 UPDATE user_info SET activation=:code WHERE username=$id and length(:code) >= 16
 RETURNING
   'redirect' AS component,
   'comptes.sql' as link;
   
