SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

-- Seul le conducteur du trajet peut valider ses passagers
SELECT 'redirect' AS component, '/index.sql?restriction' AS link
WHERE NOT EXISTS (SELECT 1 FROM resa JOIN trajets ON trajets.id = resa.trajet_id WHERE resa.id = $id AND trajets.user_id = $utilisateur);

SET valide = (SELECT validation FROM resa WHERE id = $id);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'alert' AS component,
    CASE WHEN $valide = '1' THEN 'Tu peux joindre un message à cette annulation. Il sera envoyé à ton passager dans le mail d''information.' ELSE 'Tu peux joindre un message à cette validation. Il sera envoyé à ton passager dans le mail de confirmation.' END AS description,
    'mail' AS icon,
    CASE WHEN $valide = '1' THEN 'orange' ELSE 'teal' END AS color;

SELECT 'form' AS component, 'validation_confirm.sql' AS action,
    CASE WHEN $valide = '1' THEN 'Annuler cette réservation' ELSE 'Valider le passager' END AS validate,
    'teal' AS validate_color;
SELECT 'hidden' AS type, 'id' AS name, $id AS value;
SELECT 'message' AS name, 'Message pour votre passager :' AS label, 'par exemple : heure de rendez-vous sur le point de rencontre choisi...' AS description, 'text' AS type;

SELECT 'button' AS component;
SELECT 'Retour' AS title, 'index.sql?tab=3&stab=1' AS link, 'secondary' AS outline;
