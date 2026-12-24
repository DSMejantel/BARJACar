
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

-- Étapes
SELECT 'steps' AS component, TRUE AS counter, 'teal' AS color;
SELECT 'Formulaire' AS title, 'forms' AS icon, 'Données personnelles' AS description;
SELECT 'Vérification' AS title, 'eye-check' AS icon, 'Confirmer en saisissant le code reçu' AS description, TRUE AS active;
SELECT 'Création' AS title, 'Saisie du mot de passe' AS description, 'lock' AS icon;
SELECT 'Validation' AS title, 'check' AS icon;

SELECT 'alert' AS component,
    CASE WHEN $erreur IS NULL THEN 'Vérification de votre adresse de courriel' ELSE 'Code incorrect ou expiré' END AS title,
    CASE WHEN $erreur IS NULL THEN 'Si cette adresse n''a pas déjà de compte, un code de validation vient d''y être envoyé. Pensez à vérifier les indésirables.' ELSE 'Vérifiez le code reçu. Après 5 essais ou 30 minutes, il faut recommencer l''inscription.' END AS description,
    'mail' AS icon,
    CASE WHEN $erreur IS NULL THEN 'green' ELSE 'red' END AS color;

SELECT 'form' AS component, 'Validation de mon compte utilisateur' AS title, 'create_verification.sql' AS action, 'Vérification' AS validate, 'teal' AS validate_color;
SELECT 'hidden' AS type, 'jeton' AS name, $jeton AS value;
SELECT 'Code de validation :' AS label, 'validation' AS name, 'text' AS type, 'saisir le code reçu par courriel' AS placeholder, 'one-time-code' AS autocomplete, TRUE AS required;
