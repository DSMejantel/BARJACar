SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, 'suggestion.sql' AS link
WHERE sqlpage.request_method() <> 'POST' OR trim(coalesce(:idee, '')) = '';

-- Pas plus de 10 envois par jour et par personne
SELECT 'redirect' AS component, 'suggestion.sql' AS link
WHERE (SELECT count(*) FROM tentatives WHERE cle = 'idee:' || $utilisateur AND created_at > datetime('now', '-1 day')) >= 10;
INSERT INTO tentatives (cle) VALUES ('idee:' || $utilisateur);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

INSERT INTO idees (idee, username, lecture, validation) VALUES (substr(:idee, 1, 5000), $utilisateur, -1, -1);

-- La copie part à l'adresse enregistrée du compte, pas à une adresse fournie par le formulaire
SET courriel = (SELECT courriel FROM user_info WHERE username = $utilisateur);
SET result = sqlpage.send_mail(json_object(
    'to', 'mairie-de-barjac48@wanadoo.fr',
    'cc', $courriel,
    'subject', 'Suggestion pour l''appli BARJACar',
    'body_md', 'Bonjour, ' || char(10) || char(10) || '**' || $utilisateur || '** a proposé cette remarque :' || char(10) || char(10) || replace(substr(:idee, 1, 5000), '[', '&#91;')
));

SELECT 'alert' AS component,
    CASE WHEN json_extract($result, '$.status') = 'accepted' THEN 'Validé !' ELSE 'Problème !' END AS title,
    CASE WHEN json_extract($result, '$.status') = 'accepted' THEN 'success' ELSE 'danger' END AS color,
    CASE WHEN json_extract($result, '$.status') = 'accepted' THEN 'La demande a bien été transmise. Vous en recevrez une copie.' ELSE 'Erreur dans l''envoi du message' END AS description;
SELECT 'Retour' AS title, '/comptes/user.sql?tab=Ma boîte à idées' AS link;
