SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, '/comptes/user.sql?tab=Mes préférences' AS link
WHERE sqlpage.request_method() <> 'POST' OR trim(coalesce(:depart, '')) = '';

DELETE FROM pref_dep WHERE user_id = $utilisateur;
INSERT INTO pref_dep (user_id, depart) VALUES ($utilisateur, substr(:depart, 1, 200));

SELECT 'redirect' AS component, '/comptes/user.sql?tab=Mes préférences' AS link;
