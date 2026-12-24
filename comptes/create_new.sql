-- Le compte n'est créé que si le code reçu par courriel a été validé
SELECT 'redirect' AS component, 'create_new_welcome_message.sql?error=3' AS link
WHERE NOT EXISTS (SELECT 1 FROM codes_verification WHERE id = :jeton AND usage = 'compte' AND valide = 1 AND created_at > datetime('now', '-60 minutes'));

SELECT 'redirect' AS component, 'create_new_welcome_message.sql?error=4' AS link
WHERE length(coalesce(:password, '')) < 8 OR NOT glob('*[a-z]*', :password) OR NOT glob('*[A-Z]*', :password) OR NOT glob('*[0-9]*', :password) OR NOT glob('*[^A-Za-z0-9]*', :password);

SELECT 'redirect' AS component, 'create_new_welcome_message.sql?error=1' AS link
WHERE EXISTS (SELECT 1 FROM user_info u JOIN codes_verification c ON lower(c.username) = lower(u.username) WHERE c.id = :jeton);
SELECT 'redirect' AS component, 'create_new_welcome_message.sql?error=2' AS link
WHERE EXISTS (SELECT 1 FROM user_info u JOIN codes_verification c ON lower(c.courriel) = lower(u.courriel) WHERE c.id = :jeton);

SET empreinte = sqlpage.hash_password(:password);
INSERT INTO user_info (username, password_hash, nom, prenom, groupe, tel, courriel, consentement)
SELECT username, $empreinte, nom, prenom, 1, tel, courriel, 1
FROM codes_verification WHERE id = :jeton AND usage = 'compte' AND valide = 1;

DELETE FROM codes_verification WHERE id = :jeton;

SELECT 'redirect' AS component, 'create_new_welcome_message.sql' AS link;
