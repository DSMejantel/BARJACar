-- Chaque essai est compté, puis le code est comparé côté serveur
UPDATE codes_verification SET essais = essais + 1 WHERE id = :jeton AND usage = 'compte';

SET jeton_valide = sqlpage.random_string(32);
UPDATE codes_verification SET valide = 1, id = $jeton_valide
WHERE id = :jeton AND usage = 'compte' AND valide = 0
  AND code = trim(:validation)
  AND essais <= 5
  AND created_at > datetime('now', '-30 minutes');

SELECT 'redirect' AS component, 'create_code.sql?erreur=1&jeton=' || sqlpage.url_encode(coalesce(:jeton, '')) AS link
WHERE NOT EXISTS (SELECT 1 FROM codes_verification WHERE id = $jeton_valide AND valide = 1);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

-- Étapes
SELECT 'steps' AS component, TRUE AS counter, 'teal' AS color;
SELECT 'Formulaire' AS title, 'forms' AS icon, 'Données personnelles' AS description;
SELECT 'Vérification' AS title, 'eye-check' AS icon, 'Confirmer en saisissant le code reçu' AS description;
SELECT 'Création' AS title, 'Saisie du mot de passe' AS description, 'lock' AS icon, TRUE AS active;
SELECT 'Validation' AS title, 'check' AS icon;

SELECT 'alert' AS component, 'Validation correcte' AS title, 'Le code est valide.' AS description, 'check' AS icon, 'green' AS color;

SELECT 'form' AS component, 'Finalisation de mon compte utilisateur' AS title, 'create_new.sql' AS action, 'Créer' AS validate, 'teal' AS validate_color;
SELECT 'hidden' AS type, 'jeton' AS name, $jeton_valide AS value;
SELECT 'Mot de passe' AS label, 'password' AS name, 'password' AS type, '^(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[^A-Za-z0-9]).{8,}$' AS pattern, 'Au moins 8 caractères, dont une minuscule, une majuscule, un chiffre et un caractère spécial.' AS description, 6 AS width, TRUE AS required;
