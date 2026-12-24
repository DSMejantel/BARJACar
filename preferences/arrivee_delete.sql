SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
DELETE FROM pref_arr WHERE arrivee = $id AND user_id = $utilisateur;
SELECT 'redirect' AS component, '/comptes/user.sql?tab=Mes préférences' AS link;
