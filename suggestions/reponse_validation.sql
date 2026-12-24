SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
 SET group_id = (SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session'));
SELECT 'redirect' AS component,
        '/index.sql?restriction' AS link
        WHERE coalesce(CAST($group_id AS INTEGER), 0) < 4;


UPDATE idees SET validation=coalesce(:validation,-1), reponse=:reponse WHERE id=:idee;

-- Insertion de la notification de réponse
INSERT INTO notifications (user_id, title, message)
SELECT 
    username,
    'Réponse à votre suggestion',
    :reponse
FROM idees
WHERE id = :idee AND :reponse <> '' AND EXISTS (SELECT 1 FROM user_info WHERE user_info.username = idees.username);

-- Envoi immédiat du push (service local send-pushes-server) ; sans effet s'il est indisponible, le filet de sécurité prend le relais
SET push_trigger = sqlpage.fetch('http://127.0.0.1:8088/flush');

SELECT 'redirect' AS component,
        '/comptes/comptes.sql?tab=Suggestions' AS link








