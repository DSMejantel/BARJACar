SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'redirect' AS component, '/index.sql?restriction' AS link WHERE CAST($group_id AS INTEGER) < 4;

-- Une aire utilisée par un trajet ou une réservation n'est pas supprimée
DELETE FROM aires WHERE id = $id
  AND NOT EXISTS (SELECT 1 FROM arrets WHERE aire_id = aires.id)
  AND NOT EXISTS (SELECT 1 FROM resa WHERE aire = aires.id);
SELECT 'redirect' AS component, '/aires.sql' AS link;
