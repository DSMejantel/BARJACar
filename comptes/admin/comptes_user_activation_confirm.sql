-- Limite les essais : 10 par identifiant sur 15 minutes
SELECT 'redirect' AS component, 'signin.sql?activation' AS link
WHERE (SELECT count(*) FROM tentatives WHERE cle = 'activation:' || lower(:username) AND created_at > datetime('now', '-15 minutes')) >= 10;
INSERT INTO tentatives (cle) SELECT 'activation:' || lower(:username) WHERE :username IS NOT NULL;

-- Refus par défaut : le code doit exister ET correspondre
SELECT 'redirect' AS component, 'signin.sql?activation' AS link
WHERE NOT EXISTS (SELECT 1 FROM user_info WHERE username = :username AND activation <> '' AND activation = :code);

SELECT 'redirect' AS component, 'signin.sql?motdepasse' AS link
WHERE length(coalesce(:password, '')) < 8 OR NOT glob('*[a-z]*', :password) OR NOT glob('*[A-Z]*', :password) OR NOT glob('*[0-9]*', :password) OR NOT glob('*[^A-Za-z0-9]*', :password);

UPDATE user_info
SET password_hash = sqlpage.hash_password(:password), activation = NULL, connexion = datetime(current_timestamp, 'localtime')
WHERE username = :username AND activation = :code;

DELETE FROM login_session WHERE username = :username;
DELETE FROM tentatives WHERE cle = 'activation:' || lower(:username);

SELECT 'redirect' AS component, '/comptes/signin.sql' AS link;
