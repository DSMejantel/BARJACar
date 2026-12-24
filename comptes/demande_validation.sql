SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, 'demande.sql' AS link WHERE sqlpage.request_method() <> 'POST';

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

UPDATE user_info SET consentement = 0 WHERE username = $utilisateur;
SET courriel = (SELECT courriel FROM user_info WHERE username = $utilisateur);

SET result = sqlpage.send_mail(json_object(
    'to', 'mairie-de-barjac48@wanadoo.fr',
    'subject', 'Demande de suppression de compte',
    'body', 'Bonjour, ' || $utilisateur || ' a demandé la suppression de son compte BARJACar.'
));
SET copie = sqlpage.send_mail(json_object(
    'to', $courriel,
    'subject', 'Demande de suppression de compte',
    'body', 'Bonjour ' || $utilisateur || ', votre demande de suppression du compte BARJACar a été transmise.'
));

SELECT 'alert' AS component,
    CASE WHEN json_extract($result, '$.status') = 'accepted' THEN 'Validé !' ELSE 'Problème !' END AS title,
    CASE WHEN json_extract($result, '$.status') = 'accepted' THEN 'success' ELSE 'danger' END AS color,
    CASE WHEN json_extract($result, '$.status') = 'accepted' THEN 'La demande a bien été transmise. Vous en recevrez une copie.' ELSE 'Erreur dans l''envoi du message' END AS description;
SELECT 'Retour' AS title, '/comptes/user.sql' AS link;
