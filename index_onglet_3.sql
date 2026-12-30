-- Page aussi accessible directement : le groupe est relu dans la session, jamais dans l'URL
SET group_id = coalesce((SELECT user_info.groupe FROM login_session JOIN user_info ON user_info.username = login_session.username WHERE id = sqlpage.cookie('session')), 0);

-- Sous-Onglets Conducteur / Passager
SET CONDUCT = (SELECT count(trajets.id) FROM trajets join login_session on login_session.username=trajets.user_id WHERE login_session.id = sqlpage.cookie('session') and datetime(date(jour))>datetime(date('now', '-1 day')));
SET PASSAG = (SELECT count(resa.id) FROM resa join trajets on trajets.id=resa.trajet_id join login_session on login_session.username=resa.user_id WHERE login_session.id = sqlpage.cookie('session') and datetime(date(jour))>datetime(date('now', '-1 day')));
SET STAB_INTRO = (SELECT 1 WHERE CAST($CONDUCT AS INTEGER) >= CAST($PASSAG AS INTEGER));
SET STAB_INTRO = coalesce($STAB_INTRO, 2);
SET stab = coalesce($stab, coalesce($STAB_INTRO, 1));

SELECT 'tab' AS component, TRUE AS center;
-- Couleurs gérées par le CSS (.theme_01) : foncé si sélectionné, clair sinon.
SELECT 'Je suis CONDUCTEUR' AS title, 'index.sql?tab=3&stab=1' AS link, CASE WHEN $stab=1 THEN TRUE ELSE FALSE END AS active;
SELECT 'Je suis PASSAGER' AS title, 'index.sql?tab=3&stab=2' AS link, CASE WHEN $stab=2 THEN TRUE ELSE FALSE END AS active;

-- Confirmation après l'envoi d'un message
SELECT 'toast' AS component, 'Message envoyé' AS title,
    'Votre message a été transmis par courriel et par notification.' AS description,
    'check' AS icon, 'teal' AS color WHERE $msg = '1';

-- Conducteur ($stab = 1)
SELECT 
    'button' AS component,
    'sm'     AS size,
    'pill'   AS shape WHERE $stab=1 and $group_id>0;
SELECT 
    'Je propose un trajet' AS title,
    'trajet.sql' AS link,
    'circle-plus' AS icon,
    'teal' AS outline WHERE $stab=1 and $group_id>0;
SELECT 
    'Préférences' AS title,
    'map-star' AS icon,
    '/comptes/user.sql?tab=Mes préférences' AS link,
    'teal' AS color WHERE $stab=1 and $group_id>0;

SELECT 
    'toast' AS component,
    'toast-auto' AS id,
    'Info Conducteur' AS title,
    'N''oublie pas de valider tes passagers pour confirmer le covoiturage :'||CHAR(10)||CHAR(10)||'Change le statut de ![](/icons/toggle--1.svg) vers ![](/icons/toggle-1.svg) '||CHAR(10)||CHAR(10)||'Un mail leur sera envoyé automatiquement.' AS description_md,
    'bulb' AS icon,
    'orange' AS color
FROM login_session join trajets on login_session.username=trajets.user_id left join resa on trajets.id=resa.trajet_id
WHERE $stab=1 and login_session.id = sqlpage.cookie('session') and datetime(date(jour))>datetime(date('now')) GROUP BY trajets.user_id HAVING SUM(CASE WHEN resa.id IS NOT NULL AND coalesce(resa.validation, 0) <> 1 THEN 1 ELSE 0 END) > 0;

SELECT 
    'columns' AS component WHERE $stab=1;
SELECT 
    (SELECT journee FROM semainier WHERE position= strftime('%w',jour))||' '||strftime('%d',jour)||' '||(SELECT mois FROM calendrier WHERE position= strftime('%m',jour)) AS title,
    arrivee AS value,
    strftime('%Hh%M',heure) AS small_text,
    CASE WHEN reserves=1 THEN 'user' WHEN reserves=2 THEN 'users' WHEN reserves=3 THEN 'users-group' ELSE '' END AS icon,
    'teal' AS icon_color,
    json_array(json_object('icon','map-route','color','teal','link','/trajet_carte.sql?id='||trajets.id,'description','Voir le trajet sur la carte')) AS item,
    CASE WHEN reserves=0 THEN '[![](/icons/clock-code.svg)](trajet_clock.sql?id='||trajets.id||')'||' modification de l''heure'||CHAR(10)||CHAR(10) END AS description_md,
    coalesce(group_concat(('![passager](/icons/user-'||resa.places||'-'||validation||'.svg)'||' '||coalesce(replace(resa.user_id, '[', '&#91;'), 'Passager')||' - '||coalesce(covoit, '')|| ('[![](/icons/toggle-'||validation||'.svg)](validation.sql?id='||resa.id||')')||CHAR(10)||CHAR(10)||coalesce(replace(resa.infos, '[', '&#91;'),'')||CHAR(10)||CHAR(10)||CASE WHEN resa.validation=1 THEN coalesce(resa.tel, '')||' '||coalesce(resa.courriel, '')||CHAR(10)||CHAR(10)||'[![](/icons/messages.svg) Écrire à ce passager](/message.sql?resa='||resa.id||')' ELSE '_Coordonnées communiquées une fois le passager validé._' END), CHAR(10)||CHAR(10)),'Aucun passager') AS description_md,
    'teal' AS value_color,
    CASE WHEN reserves=0 THEN '/trajet_delete.sql?trajet_id='||trajets.id END AS link,
    CASE WHEN reserves=0 THEN 'Supprimer' END AS button_text,
    CASE WHEN reserves=0 THEN 'orange' END AS button_color
FROM trajets LEFT JOIN resa on resa.trajet_id=trajets.id JOIN user_info on trajets.user_id=username LEFT JOIN aires on aires.id=resa.aire 
WHERE trajets.user_id=(SELECT user_info.username FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')) and $stab=1 and datetime(date(jour))>datetime(date('now', '-1 day')) GROUP BY trajets.id ORDER BY jour,heure ASC;

-- Passager ($stab = 2)
SELECT 
    'button' AS component,
    'sm'     AS size,
    'pill'   AS shape WHERE $stab=2 and $group_id>0;
SELECT 
    'Je demande une destination' AS title,
    'besoin.sql' AS link,
    'circle-plus' AS icon,
    'teal' AS outline WHERE $stab=2 and $group_id>0;

SELECT 
    'columns' AS component WHERE $stab=2;
SELECT 
    (SELECT journee FROM semainier WHERE position= strftime('%w',jour))||' '||strftime('%d',jour)||' '||(SELECT mois FROM calendrier WHERE position= strftime('%m',jour)) AS title,
    arrivee AS value,
    strftime('%Hh%M',heure) AS small_text,
    'bus-stop' AS icon,
    'teal' AS icon_color,
    json_object('icon','steering-wheel','color','teal','description',trajets.user_id) AS item,
    json_object('icon','info-circle','color','teal','description',coalesce(trajets.infos,'pas d''infos')) AS item,
    CASE WHEN validation=1 THEN json_object('icon','phone','color','teal','description',coalesce(user_info.tel,'non renseigné'))
         ELSE json_object('icon','clock','color','orange','description','Coordonnées du conducteur affichées après validation') END AS item,
    CASE WHEN validation=1 THEN json_object('icon','mail','color','teal','description',coalesce(user_info.courriel,'-')) END AS item,
    CASE WHEN validation=1 THEN json_object('icon','messages','color','teal','link','/message.sql?resa='||resa.id,'description','Écrire au conducteur') END AS item,
    json_object('icon','map-route','color','teal','link','/trajet_carte.sql?id='||trajets.id,'description','Voir le trajet sur la carte') AS item,
CASE
  WHEN validation = 1 THEN '![validé](/icons/toggle-1.svg) Validé' || CHAR(10) || CHAR(10) || covoit
  ELSE '![en attente](/icons/toggle--1.svg) En attente' || CHAR(10) || CHAR(10) || covoit
END AS description_md,
    'teal' AS value_color,
    '/resa_delete.sql?trajet_id='||trajets.id||'&delete_id='||resa.id AS link,
    'Annuler' AS button_text,
    'orange' AS button_color
FROM trajets JOIN resa on resa.trajet_id=trajets.id JOIN user_info on trajets.user_id=username JOIN aires on aires.id=resa.aire 
WHERE resa.user_id=(SELECT user_info.username FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')) and $stab=2 and datetime(date(jour))>datetime(date('now', '-1 day')) ORDER BY jour,heure ASC;
