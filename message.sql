-- /message.sql?resa=<id>
-- Écrire à l'autre partie d'un covoiturage (conducteur <-> passager) : courriel + notification.
-- Sécurité : l'utilisateur connecté doit être le conducteur OU le passager de cette réservation,
-- et la réservation doit être validée (comme pour l'affichage des coordonnées).

SELECT 'redirect' AS component, '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- Identité depuis la session, jamais depuis l'URL
SET moi = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));
SET rid = CAST($resa AS INTEGER);

-- Les deux parties de la réservation
SET conducteur = (SELECT t.user_id FROM resa r JOIN trajets t ON t.id = r.trajet_id WHERE r.id = $rid);
SET passager   = (SELECT user_id FROM resa WHERE id = $rid);
SET validee    = (SELECT validation FROM resa WHERE id = $rid);

-- Destinataire = l'autre partie ; NULL si l'utilisateur n'est pas concerné
SET destinataire = CASE WHEN $moi = $conducteur THEN $passager
                        WHEN $moi = $passager   THEN $conducteur END;

-- Refus : non concerné, réservation inconnue ou non validée
SELECT 'redirect' AS component, '/index.sql?tab=3' AS link
WHERE $destinataire IS NULL OR coalesce(CAST($validee AS INTEGER), 0) <> 1;

SET dest_mail  = (SELECT courriel FROM user_info WHERE username = $destinataire);
SET exp_mail   = (SELECT courriel FROM user_info WHERE username = $moi);
SET dest_role  = CASE WHEN $moi = $conducteur THEN 'votre passager ' || $passager
                      ELSE 'votre conducteur ' || $conducteur END;
SET trajet_txt = (SELECT replace(arrivee, '[', '&#91;') || ' le ' || strftime('%d/%m/%Y', jour) || ' à ' || strftime('%Hh%M', heure)
                  FROM trajets t JOIN resa r ON r.trajet_id = t.id WHERE r.id = $rid);
SET corps = NULLIF(TRIM(substr(:message, 1, 1000)), '');

-- ===== Envoi (POST avec un message non vide) =====
-- Courriel au destinataire (adresse issue du compte, jamais de l'URL)
SET result = (SELECT sqlpage.send_mail(json_object(
    'to', $dest_mail,
    'subject', 'Message de ' || $moi || ' – covoiturage BARJACar',
    'body_md', 'Bonjour,' || CHAR(10) || CHAR(10)
      || '**' || $moi || '** vous écrit au sujet du covoiturage pour **' || $trajet_txt || '** :' || CHAR(10) || CHAR(10)
      || '> ' || replace($corps, CHAR(10), CHAR(10) || '> ') || CHAR(10) || CHAR(10)
      || 'Pour lui répondre : ' || coalesce($exp_mail, '(adresse non renseignée)') || CHAR(10) || CHAR(10)
      || '— envoyé via [BARJACar](https://covoiturage.barjac-en-lozere.fr)'
  ))
  WHERE sqlpage.request_method() = 'POST' AND $corps IS NOT NULL AND $dest_mail IS NOT NULL);

-- Notification in-app (avec un lien « Répondre » vers la même conversation)
INSERT INTO notifications (user_id, title, message, lien)
SELECT $destinataire, 'Message de ' || $moi || ' (covoiturage)', $corps, '/message.sql?resa=' || $rid
WHERE sqlpage.request_method() = 'POST' AND $corps IS NOT NULL;

-- Envoi immédiat du push ; sans effet si le service est indisponible
SET push_trigger = (SELECT sqlpage.fetch('http://127.0.0.1:8088/flush')
  WHERE sqlpage.request_method() = 'POST' AND $corps IS NOT NULL);

SELECT 'redirect' AS component,
       '/index.sql?tab=3&stab=' || CASE WHEN $moi = $conducteur THEN '1' ELSE '2' END || '&msg=1' AS link
WHERE sqlpage.request_method() = 'POST' AND $corps IS NOT NULL;

-- ===== Formulaire (GET) =====
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'button' AS component;
SELECT 'Retour à mes trajets' AS title, '/index.sql?tab=3' AS link, 'arrow-left' AS icon, 'teal' AS outline;

SELECT 'text' AS component,
  '### Message à ' || $dest_role || CHAR(10) || CHAR(10)
  || 'Covoiturage : **' || $trajet_txt || '**' || CHAR(10) || CHAR(10)
  || 'Il sera prévenu par courriel et par une notification dans l''application.' AS contents_md;

SELECT 'form' AS component, '/message.sql?resa=' || $rid AS action, 'Envoyer le message' AS validate, 'teal' AS validate_color;
SELECT 'message' AS name, 'textarea' AS type, 'Votre message' AS label, TRUE AS required, 6 AS rows, 'Bonjour, ...' AS placeholder;
