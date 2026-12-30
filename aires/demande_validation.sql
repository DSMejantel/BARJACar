SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

-- Il faut un nom et des coordonnées valides
SELECT 'redirect' AS component, 'demande.sql' AS link
WHERE sqlpage.request_method() <> 'POST'
   OR trim(coalesce(:covoit, '')) = ''
   OR coalesce(:Lat, '') = '' OR coalesce(:Lon, '') = '';

-- Pas plus de 10 demandes par jour et par personne
SELECT 'redirect' AS component, 'demande.sql' AS link
WHERE (SELECT count(*) FROM tentatives WHERE cle = 'aire:' || $utilisateur AND created_at > datetime('now', '-1 day')) >= 10;
INSERT INTO tentatives (cle) VALUES ('aire:' || $utilisateur);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

-- Enregistrement de l'aire EN ATTENTE de validation (valide = 0)
INSERT INTO aires (covoit, covoit_Lat, covoit_Lon, prive, valide, demandeur)
VALUES (substr(trim(:covoit), 1, 120), :Lat, :Lon, 0, 0, $utilisateur);

-- Notification à la collectivité (copie au demandeur)
SET courriel = (SELECT courriel FROM user_info WHERE username = $utilisateur);
SET result = sqlpage.send_mail(json_object(
    'to', 'mairie-de-barjac48@wanadoo.fr',
    'cc', $courriel,
    'subject', 'Demande de point de covoiturage sur BARJACar',
    'body_md', 'Bonjour,' || char(10) || char(10)
        || '**' || $utilisateur || '** propose un nouveau point de covoiturage :' || char(10) || char(10)
        || '- Nom : ' || replace(substr(trim(:covoit), 1, 120), '[', '&#91;') || char(10)
        || '- Coordonnées : ' || :Lat || ', ' || :Lon || char(10) || char(10)
        || 'À examiner et valider dans l''onglet « Demandes » de la page des aires.'
));

SELECT 'alert' AS component,
    'Demande envoyée' AS title,
    'success' AS color,
    'check' AS icon,
    'Votre point a bien été proposé. Il apparaîtra sur les trajets une fois validé par la collectivité.' AS description;
SELECT 'button' as component;
SELECT '/index.sql?tab=5' AS link, 'Retour à la carte des aires' AS title, 'arrow-left' as icon, 'teal' as outline;
