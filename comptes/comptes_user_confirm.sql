SELECT 'redirect' AS component,
       '/comptes/signin.sql?error' AS link
WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id = sqlpage.cookie('session'));

-- L'identité vient toujours de la session, jamais du formulaire ni de l'URL
SET utilisateur = (SELECT username FROM login_session WHERE id = sqlpage.cookie('session'));

SELECT 'redirect' AS component, '/comptes/comptes_user.sql?erreur=1' AS link
WHERE trim(coalesce(:nom, '')) = '' OR trim(coalesce(:prenom, '')) = ''
   OR coalesce(:courriel, '') NOT LIKE '%_@_%._%' OR glob('*[ ,;<>]*', :courriel) OR length(:courriel) > 200
   OR EXISTS (SELECT 1 FROM user_info WHERE lower(courriel) = lower(:courriel) AND username <> $utilisateur);

UPDATE user_info
SET nom = substr(:nom, 1, 100), prenom = substr(:prenom, 1, 100), tel = substr(:tel, 1, 30), courriel = :courriel
WHERE username = $utilisateur;

SELECT 'redirect' AS component, '/comptes/user.sql' AS link;
