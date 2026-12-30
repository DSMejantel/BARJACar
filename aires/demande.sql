SELECT 'redirect' AS component,
        '/comptes/signin.sql?error' AS link
 WHERE NOT EXISTS (SELECT 1 FROM login_session WHERE id=sqlpage.cookie('session'));

--Menu
SET group_id = coalesce((SELECT user_info.groupe FROM login_session join user_info on user_info.username=login_session.username WHERE id = sqlpage.cookie('session')),0);
SELECT 'dynamic' AS component, sqlpage.run_sql('shell.sql') AS properties;

SELECT 'text' AS component,
    '## Demander un nouveau point de covoiturage' || CHAR(10) || CHAR(10)
    || 'Placez le point sur la carte (clic puis déplacement du marqueur), donnez-lui un nom, et envoyez votre demande. '
    || 'Elle sera examinée et validée par la collectivité avant d''apparaître sur les trajets.' AS contents_md;

--- Carte de saisie : cliquer pour positionner le point (marqueur déplaçable)
SELECT 'html' AS component,
    '<div class="form-label">Positionner le point sur la carte</div>'
    || '<div id="map" style="height:420px;border-radius:8px;border:1px solid #dce1e7;margin-bottom:.5rem" '
    || 'data-lat="44.52" data-lon="3.50" data-zoom="12" data-points="/aires/points_json.sql" data-id=""></div>'
    || '<small class="text-secondary">Cliquez sur la carte pour placer le point (marqueur déplaçable). '
    || 'Les coordonnées se remplissent automatiquement ; vous pouvez aussi les saisir à la main.</small>' AS html;

--- Formulaire : poste vers demande_validation.sql (enregistre une aire en attente)
SELECT 'form' AS component, 'aire' as id, 'demande_validation.sql' AS action, '' AS validate, 'teal' as validate_color;
SELECT 'Nom du point (lieu-dit, repère...)' AS label, 'covoit' AS name, 'bus-stop' as prefix_icon, 'Ex. : Parking de la mairie' as placeholder, TRUE as required;
SELECT 'Latitude' AS label, 'Lat' AS name, 'world-latitude' as prefix_icon, 4 as width, TRUE as required;
SELECT 'Longitude' AS label, 'Lon' AS name, 'world-longitude' as prefix_icon, 4 as width, TRUE as required;

SELECT 'button' as component;
SELECT 'demande_validation.sql' as link, 'aire' as form, 'teal' as color, 'send' as icon, 'J''envoie ma demande' as title;
