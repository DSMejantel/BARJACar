-- Le mot de passe n'est changé que si le code reçu par courriel a été validé
SET compte = (SELECT username FROM codes_verification WHERE id = :jeton AND usage = 'mdp' AND valide = 1 AND created_at > datetime('now', '-60 minutes'));

SELECT 'redirect' AS component, '/index.sql?code_incorrect' AS link
WHERE $compte IS NULL OR length(coalesce(:password, '')) < 8 OR NOT glob('*[a-z]*', :password) OR NOT glob('*[A-Z]*', :password) OR NOT glob('*[0-9]*', :password) OR NOT glob('*[^A-Za-z0-9]*', :password);

UPDATE user_info SET password_hash = sqlpage.hash_password(:password), activation = NULL WHERE username = $compte;
DELETE FROM login_session WHERE username = $compte;
DELETE FROM codes_verification WHERE username = $compte AND usage = 'mdp';
DELETE FROM tentatives WHERE cle = 'login:' || lower($compte);

SELECT 'redirect' AS component, 'create_new_mdp.sql' AS link;
