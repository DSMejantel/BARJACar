SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

-- Seul le passager peut annuler sa réservation ; le trajet est déduit de la réservation
SET trajet = (SELECT trajet_id FROM resa WHERE id = :delete_id AND user_id = $utilisateur AND sqlpage.request_method() = 'POST');
SELECT 'redirect' AS component, '/index.sql?restriction' AS link WHERE $trajet IS NULL;

DELETE FROM resa WHERE id = :delete_id AND user_id = $utilisateur;
UPDATE trajets SET reserves = (SELECT coalesce(sum(places), 0) FROM resa WHERE trajet_id = trajets.id) WHERE id = $trajet;

SET result = sqlpage.send_mail(json_object(
    'to', (SELECT courriel FROM user_info JOIN trajets ON user_info.username = trajets.user_id WHERE trajets.id = $trajet),
    'subject', 'Réservation annulée sur BARJACar',
    'body_md', 'Bonjour, ' || CHAR(10) || CHAR(10) || '**' || $utilisateur || '** a annulé sa réservation de covoiturage pour ' || (SELECT replace(arrivee, '[', '&#91;') FROM trajets WHERE id = $trajet) || ' **le ' || (SELECT strftime('%d/%m/%Y', jour) FROM trajets WHERE id = $trajet) || '**.'
));

INSERT INTO notifications (user_id, title, message)
SELECT user_id, 'Réservation annulée sur BARJACar',
    'Le passager ' || $utilisateur || ' a annulé la réservation pour ' || arrivee || ' le ' || strftime('%d/%m/%Y', jour) || '.'
FROM trajets WHERE id = $trajet AND user_id IS NOT NULL;

-- Envoi immédiat du push (service local send-pushes-server) ; sans effet s'il est indisponible, le filet de sécurité prend le relais
SET push_trigger = sqlpage.fetch('http://127.0.0.1:8088/flush');

SELECT 'redirect' AS component, '/index.sql?tab=3&stab=2' AS link;
