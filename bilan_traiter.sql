SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, '/index.sql?restriction' AS link WHERE CAST($group_id AS INTEGER) < 3;
SELECT 'redirect' AS component, '/bilan.sql' AS link WHERE NOT glob('[0-9][0-9][0-9][0-9]-[0-9][0-9]', coalesce($mois, ''));

INSERT INTO bilan_mois (mois, traite, traite_le, traite_par)
VALUES ($mois, 1, datetime('now', 'localtime'), $utilisateur)
ON CONFLICT(mois) DO UPDATE SET traite = 1 - traite, traite_le = datetime('now', 'localtime'), traite_par = $utilisateur;

SELECT 'redirect' AS component, '/bilan.sql' AS link;
