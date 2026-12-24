SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, 'index.sql?tab=2' AS link WHERE sqlpage.request_method() <> 'POST';

SET avant = (SELECT coalesce(max(id), 0) FROM resa WHERE user_id = $utilisateur AND trajet_id = :id);

-- Contrôle et enregistrement en une seule instruction : deux passagers simultanés ne peuvent pas prendre la même place.
-- Téléphone et courriel viennent du compte, pas du formulaire.
INSERT INTO resa (user_id, trajet_id, places, aire, tel, courriel, validation, infos)
SELECT u.username, t.id, CAST(:places AS INTEGER), CAST(:aire AS INTEGER), u.tel, u.courriel, -1, NULLIF(substr(:infos, 1, 500), '')
FROM trajets t
JOIN user_info u ON u.username = $utilisateur
JOIN arrets ON arrets.trajet_id = t.id AND arrets.aire_id = CAST(:aire AS INTEGER)
WHERE t.id = :id
  AND t.user_id <> $utilisateur
  AND date(t.jour) >= date('now')
  AND CAST(:places AS INTEGER) >= 1
  AND t.places - (SELECT coalesce(sum(r.places), 0) FROM resa r WHERE r.trajet_id = t.id) >= CAST(:places AS INTEGER)
LIMIT 1;

-- Rien n'a été enregistré : places insuffisantes, trajet passé, inconnu ou proposé par la personne elle-même
SELECT 'redirect' AS component, 'index.sql?tab=2&booking=0' AS link
WHERE (SELECT coalesce(max(id), 0) FROM resa WHERE user_id = $utilisateur AND trajet_id = :id) = CAST($avant AS INTEGER);

UPDATE trajets SET reserves = (SELECT coalesce(sum(places), 0) FROM resa WHERE trajet_id = trajets.id) WHERE id = :id;

SET result = sqlpage.send_mail(json_object(
    'to', (SELECT courriel FROM user_info JOIN trajets ON user_info.username = trajets.user_id WHERE trajets.id = :id),
    'subject', 'Réservation à confirmer sur BARJACar',
    'body_md', 'Bonjour,' || CHAR(10) || CHAR(10) || '**' || $utilisateur || '** souhaite profiter de l''offre de covoiturage pour **' || (SELECT replace(arrivee, '[', '&#91;') FROM trajets WHERE id = :id) || '** le ' || (SELECT strftime('%d/%m/%Y', jour) FROM trajets WHERE id = :id) || '.' || CHAR(10) || CHAR(10) || 'Vous pouvez lui confirmer et l''avertir en allant sur **[BARJACar](https://covoiturage.barjac-en-lozere.fr)**.'
));

INSERT INTO notifications (user_id, title, message)
SELECT user_id, 'Réservation à confirmer sur BARJACar',
    $utilisateur || ' souhaite profiter de l''offre de covoiturage pour ' || arrivee || ' le ' || strftime('%d/%m/%Y', jour) || coalesce('.' || CHAR(10) || 'Précisions : ' || NULLIF(substr(:infos, 1, 500), ''), '.')
FROM trajets WHERE id = :id;

-- Envoi immédiat du push (service local send-pushes-server) ; sans effet s'il est indisponible, le filet de sécurité prend le relais
SET push_trigger = sqlpage.fetch('http://127.0.0.1:8088/flush');

SELECT 'redirect' AS component, 'index.sql?tab=2&booking=1' AS link;
