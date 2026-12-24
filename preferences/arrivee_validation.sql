SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, '/comptes/user.sql?tab=Mes préférences' AS link
WHERE sqlpage.request_method() <> 'POST' OR trim(coalesce(:arrivee, '')) = '';

DELETE FROM pref_arr WHERE user_id = $utilisateur;
INSERT INTO pref_arr (user_id, arrivee) VALUES ($utilisateur, substr(:arrivee, 1, 200));

SELECT 'redirect' AS component, '/comptes/user.sql?tab=Mes préférences' AS link;
