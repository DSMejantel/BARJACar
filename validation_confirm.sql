SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, 'index.sql?tab=3' AS link WHERE sqlpage.request_method() <> 'POST';

-- Seul le conducteur du trajet peut valider ses passagers
SELECT 'redirect' AS component, '/index.sql?restriction' AS link
WHERE NOT EXISTS (SELECT 1 FROM resa JOIN trajets ON trajets.id = resa.trajet_id WHERE resa.id = :id AND trajets.user_id = $utilisateur);

UPDATE resa SET validation = CASE WHEN validation = 1 THEN -1 ELSE 1 END WHERE id = :id;

SET passager = (SELECT user_id FROM resa WHERE id = :id);
SET valide = (SELECT validation FROM resa WHERE id = :id);
SET trajet = (SELECT trajet_id FROM resa WHERE id = :id);
SET arrivee = (SELECT arrivee FROM trajets WHERE id = $trajet);
SET jour = (SELECT strftime('%d/%m/%Y', jour) FROM trajets WHERE id = $trajet);
SET aire = (SELECT covoit FROM aires JOIN resa ON resa.aire = aires.id WHERE resa.id = :id);
SET message = substr(coalesce(:message, ''), 1, 500);

SET result = sqlpage.send_mail(json_object(
    'to', (SELECT courriel FROM resa WHERE id = :id),
    'subject', 'Mise à jour de votre réservation',
    'body_md', 'Bonjour, ' || char(10) || char(10) ||
        CASE WHEN $valide = '1' THEN '**' || $utilisateur || '** a validé votre demande de covoiturage par ' || coalesce($aire, 'le point de rencontre choisi') || ' pour '
             ELSE 'Votre réservation de covoiturage a été **annulée** pour ' END
        || replace($arrivee, '[', '&#91;') || ' le **' || $jour || '**' || char(10) || char(10) || replace($message, '[', '&#91;')
));

INSERT INTO notifications (user_id, title, message)
SELECT username, 'Modification du statut de votre réservation',
    CASE WHEN $valide = '1' THEN 'Votre demande de covoiturage a été confirmée pour ' ELSE 'Votre réservation de covoiturage a été annulée pour ' END
    || $arrivee || ' le **' || $jour || '**. ' || $message
FROM user_info WHERE username = $passager;

-- Envoi immédiat du push (service local send-pushes-server) ; sans effet s'il est indisponible, le filet de sécurité prend le relais
SET push_trigger = sqlpage.fetch('http://127.0.0.1:8088/flush');

SELECT 'redirect' AS component, 'index.sql?tab=3' AS link;
