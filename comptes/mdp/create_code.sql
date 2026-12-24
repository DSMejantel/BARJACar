
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'alert' AS component,
    CASE WHEN $erreur IS NULL THEN 'Demande enregistrée' ELSE 'Code incorrect ou expiré' END AS title,
    CASE WHEN $erreur IS NULL THEN 'Si un compte correspond, un code de validation vient d''être envoyé à son adresse de courriel.' ELSE 'Vérifiez le code reçu. Après 5 essais ou 30 minutes, il faut demander un nouveau code.' END AS description,
    'mail' AS icon,
    CASE WHEN $erreur IS NULL THEN 'green' ELSE 'red' END AS color;
SELECT 'Demander un nouveau code' AS title, '/comptes/mdp/create.sql' AS link;

SELECT 'form' AS component, 'Mot de passe oublié' AS title, 'create_verification.sql' AS action, 'Vérification' AS validate, 'teal' AS validate_color;
SELECT 'hidden' AS type, 'jeton' AS name, $jeton AS value;
SELECT 'Code de validation :' AS label, 'validation' AS name, 'text' AS type, 'saisir le code reçu par courriel' AS placeholder, 'one-time-code' AS autocomplete, TRUE AS required;
