-- Contrôle de la saisie côté serveur
SELECT 'redirect' AS component, 'create.sql?erreur=saisie' AS link
WHERE glob('*[^A-Za-z0-9À-ÖØ-öø-ÿ._-]*', coalesce(:username, ''))
   OR length(coalesce(:username, '')) NOT BETWEEN 3 AND 30
   OR trim(coalesce(:nom, '')) = '' OR trim(coalesce(:prenom, '')) = ''
   OR coalesce(:courriel, '') NOT LIKE '%_@_%._%'
   OR glob('*[ ,;<>]*', :courriel)
   OR length(:courriel) > 200
   OR :acceptation IS NULL;

-- Le pseudo est public (il s'affiche sur les trajets) : on peut dire qu'il est pris.
SELECT 'redirect' AS component, 'create.sql?erreur=pseudo' AS link
WHERE EXISTS (SELECT 1 FROM user_info WHERE lower(username) = lower(:username));

-- Le courriel est privé : on ne confirme jamais à l'écran qu'il a déjà un compte.
-- La vérité part uniquement par courriel. Même page d'arrivée dans les deux cas.
-- Pas plus de 3 envois par heure vers une même adresse (toutes demandes confondues).
DELETE FROM codes_verification WHERE created_at < datetime('now', '-1 day');
SELECT 'redirect' AS component, 'create.sql?erreur=limite' AS link
WHERE (SELECT count(*) FROM codes_verification WHERE courriel = lower(:courriel) AND created_at > datetime('now', '-1 hour')) >= 3;

SET jeton = sqlpage.random_string(32);
SET code = (SELECT (abs(random()) % 900000) + 100000);
SET deja = (SELECT 1 FROM user_info WHERE lower(courriel) = lower(:courriel));

-- Adresse déjà connue : une trace pour la limite (sans code utilisable) et un rappel de connexion.
INSERT INTO codes_verification (id, usage, username, courriel, code)
SELECT $jeton, 'compte_existant', :username, lower(:courriel), '' WHERE $deja = 1;

SET rappel = (SELECT sqlpage.send_mail(json_object(
    'to', :courriel,
    'subject', 'Vous avez déjà un compte BARJACar',
    'body_md', 'Bonjour,' || char(10) || char(10) ||
        'Une inscription vient d''être tentée avec cette adresse, qui est déjà associée à un compte BARJACar. Aucun nouveau compte n''a été créé.' || char(10) || char(10) ||
        '- Se connecter : https://covoiturage.barjac-en-lozere.fr/comptes/signin.sql' || char(10) ||
        '- Mot de passe oublié : https://covoiturage.barjac-en-lozere.fr/comptes/mdp/create.sql' || char(10) || char(10) ||
        'Si vous n''êtes pas à l''origine de cette démarche, vous pouvez ignorer ce message.'
)) WHERE $deja = 1);

-- Adresse nouvelle : on enregistre le code et on l'envoie.
INSERT INTO codes_verification (id, usage, username, nom, prenom, tel, courriel, code)
SELECT $jeton, 'compte', :username, substr(:nom, 1, 100), substr(:prenom, 1, 100), NULLIF(substr(:tel, 1, 30), ''), lower(:courriel), $code
WHERE $deja IS NULL;

SET envoi = (SELECT sqlpage.send_mail(json_object(
    'to', :courriel,
    'subject', 'Enregistrement de votre compte BARJACar',
    'body', 'Votre code de validation est : ' || $code || '. Il est valable 30 minutes.'
)) WHERE $deja IS NULL);

-- Même écran que l'adresse existe ou non
SELECT 'redirect' AS component, 'create_code.sql?jeton=' || $jeton AS link;
