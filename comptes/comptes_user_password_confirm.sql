SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

-- Mêmes limites d'essais que la page de connexion
SELECT 'redirect' AS component, 'comptes_user_password.sql?erreur=1' AS link
WHERE (SELECT count(*) FROM tentatives WHERE cle = 'login:' || lower($utilisateur) AND created_at > datetime('now', '-15 minutes')) >= 10;
INSERT INTO tentatives (cle) VALUES ('login:' || lower($utilisateur));

-- Le mot de passe actuel est exigé
SELECT 'authentication' AS component,
    'comptes_user_password.sql?erreur=1' AS link,
    (SELECT password_hash FROM user_info WHERE username = $utilisateur) AS password_hash,
    :ancien AS password;
DELETE FROM tentatives WHERE cle = 'login:' || lower($utilisateur);

SELECT 'redirect' AS component, 'comptes_user_password.sql?erreur=2' AS link
WHERE length(coalesce(:password, '')) < 8 OR NOT glob('*[a-z]*', :password) OR NOT glob('*[A-Z]*', :password) OR NOT glob('*[0-9]*', :password) OR NOT glob('*[^A-Za-z0-9]*', :password);

UPDATE user_info SET password_hash = sqlpage.hash_password(:password) WHERE username = $utilisateur;

-- Déconnecte les autres appareils
DELETE FROM login_session WHERE username = $utilisateur AND id <> sqlpage.cookie('session');

SELECT 'redirect' AS component, 'user.sql' AS link;
