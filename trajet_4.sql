SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));
--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);    

SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;


-- Message si droits insuffisants sur une page
SELECT 'alert' as component,
    'Attention !' as title,
    'Vous ne possédez pas les droits suffisants pour accéder à cette page.' 
    as description_md,
    'alert-circle' as icon,
    'red' as color
WHERE $restriction IS NOT NULL;

-- Étapes
select 
    'steps'  as component,
    TRUE     as counter,
    'teal' as color;
select 'Trajet' as title, 'directions' as icon, 'Départ et arrivée' as description;
select 'Aperçu' as title, 'map-search' as icon, 'Vérification du tracé' as description;
select 'Aller' as title, 'clock' as icon, 'paramètres du ou des trajets' as description;
select 'Retour' as title, 'history' as icon, 'paramètres du ou des retours' as description;
select 'Validation' as title, 'check' as icon, 'Enregistrement' as description, TRUE as active;

-- Message : validation proposition trajet
SELECT 'alert' as component,
    'Merci !' as title,
    'La proposition de trajet a bien été prise en compte.' 
    as description_md,
    TRUE as dismissible,
    'car' as icon,
    'green' as color;

-- Validation atteinte : on ne réaffiche pas l'aperçu ; juste un retour vers « Mes trajets »
-- (onglet conducteur). Le tracé a déjà été vérifié à l'étape Aperçu.
SELECT 'button' AS component, 'lg' AS size, 'pill' AS shape;
SELECT 'Voir mes trajets' AS title, '/index.sql?tab=3&stab=1' AS link, 'arrow-back-up' AS icon, 'teal' AS color;



