-- Limite les essais : 10 échecs par identifiant sur 15 minutes
DELETE FROM tentatives WHERE created_at < datetime('now', '-1 day');
DELETE FROM login_session WHERE created_at < datetime('now', '-90 days');

SELECT 'redirect' AS component, 'signin.sql?bloque=1' AS link
WHERE (SELECT count(*) FROM tentatives WHERE cle = 'login:' || lower(:username) AND created_at > datetime('now', '-15 minutes')) >= 10;

INSERT INTO tentatives (cle) SELECT 'login:' || lower(:username) WHERE :username IS NOT NULL;

-- Le composant authentication arrête la page si le mot de passe est faux ou si l'utilisateur n'existe pas.
SELECT 'authentication' AS component,
    'signin.sql?echec=1' AS link,
    (SELECT password_hash FROM user_info WHERE username = :username) AS password_hash,
    :password AS password;

DELETE FROM tentatives WHERE cle = 'login:' || lower(:username);

INSERT INTO login_session (id, username)
VALUES (sqlpage.random_string(32), :username)
RETURNING
    'cookie' AS component,
    'session' AS name,
    id AS value,
    TRUE AS secure,
    TRUE AS http_only,
    'lax' AS same_site,   -- 'lax' (et non 'strict') : le cookie est renvoyé à la réouverture de la PWA / depuis une notification -> on reste connecté
    7776000 AS max_age; -- 90 jours

UPDATE user_info SET connexion = datetime(current_timestamp, 'localtime') WHERE username = :username;

SELECT 'redirect' AS component, '/index.sql' AS link;
