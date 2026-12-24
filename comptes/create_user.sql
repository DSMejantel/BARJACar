SELECT 'redirect' AS component,
        'signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));

SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;
        
-- Même format d'identifiant que l'inscription en ligne, et code d'activation assez long
SELECT 'redirect' AS component, 'create_user_welcome_message.sql?error&username=' AS link
WHERE glob('*[^A-Za-z0-9À-ÖØ-öø-ÿ._-]*', coalesce(:username, '')) OR length(coalesce(:username, '')) NOT BETWEEN 3 AND 30
   OR length(coalesce(:code, '')) < 16 OR trim(coalesce(:nom, '')) = '' OR trim(coalesce(:prenom, '')) = ''
   OR NOT EXISTS (SELECT 1 FROM permissions WHERE groupes_id = CAST(:groupe AS INTEGER));

    INSERT INTO user_info (username, activation, nom, prenom, groupe, tel, courriel)
    VALUES (:username, :code, :nom, :prenom, :groupe, :tel, :courriel)
    ON CONFLICT (username) DO NOTHING
    RETURNING 
     'redirect' AS component,
    'create_user_welcome_message.sql?username=' || :username AS link;

-- If we are still here, it means that the user was not created
-- because the username was already taken.
SELECT 'redirect' AS component, 'create_user_welcome_message.sql?error&username=' || :username AS link;

