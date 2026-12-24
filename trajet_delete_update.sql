SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

-- Seul le conducteur peut supprimer son trajet, et seulement sans réservation
SELECT 'redirect' AS component, '/index.sql?restriction' AS link
WHERE sqlpage.request_method() <> 'POST'
   OR NOT EXISTS (SELECT 1 FROM trajets WHERE id = :trajet_id AND user_id = $utilisateur)
   OR EXISTS (SELECT 1 FROM resa WHERE trajet_id = :trajet_id);

DELETE FROM arrets WHERE trajet_id = :trajet_id;
DELETE FROM trajets WHERE id = :trajet_id AND user_id = $utilisateur;

SELECT 'redirect' AS component, '/index.sql?tab=3&stab=1' AS link;
