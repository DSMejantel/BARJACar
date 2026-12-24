-- Mot de passe oublié : par identifiant (:username) ou par courriel (:mail)
SET compte = (SELECT username FROM user_info
              WHERE (username = :username OR (:mail <> '' AND lower(courriel) = lower(:mail)))
                AND courriel <> '' AND lower(courriel) <> 'mairie-de-barjac48@wanadoo.fr'
              LIMIT 1);
SET courriel = (SELECT lower(courriel) FROM user_info WHERE username = $compte);
SET jeton = sqlpage.random_string(32);
SET code = (SELECT (abs(random()) % 900000) + 100000);

DELETE FROM codes_verification WHERE created_at < datetime('now', '-1 day');

-- Même réponse que le compte existe ou non, pour ne révéler ni les comptes ni les adresses.
-- Pas plus de 3 courriels par heure vers une même adresse.
SELECT 'redirect' AS component, 'create_code.sql?jeton=' || $jeton AS link
WHERE $compte IS NULL
   OR (SELECT count(*) FROM codes_verification WHERE courriel = $courriel AND created_at > datetime('now', '-1 hour')) >= 3;

INSERT INTO codes_verification (id, usage, username, courriel, code)
VALUES ($jeton, 'mdp', $compte, $courriel, $code);

SET result = sqlpage.send_mail(json_object(
    'to', $courriel,
    'subject', 'Mot de passe oublié pour BARJACar',
    'body', 'Bonjour ' || $compte || ' : votre code de validation est : ' || $code || '. Il est valable 30 minutes. Si vous n''avez rien demandé, ignorez ce message.'
));

SELECT 'redirect' AS component, 'create_code.sql?jeton=' || $jeton AS link;
