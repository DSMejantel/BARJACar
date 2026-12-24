SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
-- La liste SQLPage demande déjà confirmation ; suppression limitée au propriétaire
DELETE FROM pref_dep WHERE depart = $id AND user_id = $utilisateur;
SELECT 'redirect' AS component, '/comptes/user.sql?tab=Mes préférences' AS link;
