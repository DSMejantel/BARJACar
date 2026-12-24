SELECT 'redirect' AS component,
        'signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;


--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

-- Suppression uniquement après envoi du formulaire, jamais par un simple lien ; les administrateurs sont protégés
SELECT 'redirect' AS component, 'comptes.sql' AS link
WHERE sqlpage.request_method() <> 'POST'
   OR NOT EXISTS (SELECT 1 FROM user_info WHERE username = :id AND coalesce(groupe, 0) < 4);

DELETE FROM login_session WHERE username = :id;
DELETE FROM besoins WHERE user_id = :id;
DELETE FROM idees WHERE username = :id;
DELETE FROM codes_verification WHERE username = :id;

-- Réservations du compte : libérées si le trajet est à venir, anonymisées sinon
DELETE FROM resa WHERE user_id = :id AND trajet_id IN (SELECT id FROM trajets WHERE date(jour) >= date('now'));
UPDATE resa SET user_id = NULL, tel = NULL, courriel = NULL, infos = NULL WHERE user_id = :id;

-- Trajets du compte : retirés s'ils sont à venir, anonymisés sinon
DELETE FROM resa WHERE trajet_id IN (SELECT id FROM trajets WHERE user_id = :id AND date(jour) >= date('now'));
DELETE FROM arrets WHERE trajet_id IN (SELECT id FROM trajets WHERE user_id = :id AND date(jour) >= date('now'));
DELETE FROM trajets WHERE user_id = :id AND date(jour) >= date('now');
UPDATE trajets SET user_id = NULL, infos = NULL WHERE user_id = :id;
UPDATE trajets SET reserves = (SELECT coalesce(sum(places), 0) FROM resa WHERE resa.trajet_id = trajets.id) WHERE date(jour) >= date('now');

DELETE FROM user_info WHERE username = :id
RETURNING 'text' AS component, 'Le compte a été supprimé.' AS contents;

SELECT 'hero' AS component, 'comptes.sql' AS link, 'Retour à la liste' AS link_text;
