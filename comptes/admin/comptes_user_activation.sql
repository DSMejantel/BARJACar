-- Limite les essais : 10 par identifiant sur 15 minutes
SELECT 'redirect' AS component, 'signin.sql?activation' AS link
WHERE (SELECT count(*) FROM tentatives WHERE cle = 'activation:' || lower(:username) AND created_at > datetime('now', '-15 minutes')) >= 10;
INSERT INTO tentatives (cle) SELECT 'activation:' || lower(:username) WHERE :username IS NOT NULL;

-- Refus par défaut : le code doit exister ET correspondre
SELECT 'redirect' AS component, 'signin.sql?activation' AS link
WHERE NOT EXISTS (SELECT 1 FROM user_info WHERE username = :username AND activation <> '' AND activation = :code);

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'alert' AS component, 'Alerte' AS title,
    'La création d''un mot de passe est obligatoire lors de la 1ère connexion. Vous serez redirigés vers la page de connexion ensuite.' AS description,
    'alert-triangle' AS icon, 'orange' AS color;

SELECT 'form' AS component, 'Activation du compte ' || :username AS title, 'comptes_user_activation_confirm.sql' AS action, 'Envoyer' AS validate;
SELECT 'Nouveau mot de passe' AS label, 'password' AS name, 'password' AS type, '^(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[^A-Za-z0-9]).{8,}$' AS pattern, 'Au moins 8 caractères, dont une minuscule, une majuscule, un chiffre et un caractère spécial.' AS description, 6 AS width, TRUE AS required;
SELECT 'hidden' AS type, 'username' AS name, :username AS value;
SELECT 'hidden' AS type, 'code' AS name, :code AS value;
