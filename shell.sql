SELECT 'shell' as component,
    'BARJACar' as title,
    '/' as link,
    --'car' as icon,
    '/img/barjacar_192.png' as image,
    CASE WHEN sqlpage.path() LIKE '/aires/form%' OR sqlpage.path() LIKE '/aires/aire_edit%' OR sqlpage.path() LIKE '/aires/demande%'
         THEN json_array('/css/theme_01.css', '/static/leaflet/leaflet.css')
         ELSE '/css/theme_01.css' END as css,
    TRUE as fixed_top_menu,
    'Covoiturage avec BARJACar — [Mentions légales](/mentions/mentions_legales.sql) — [Politique de confidentialité](/mentions/politique_confidentialite.sql)' as footer,
    '/favicon.ico' as favicon,
    'fr-FR' as language,
    'fluid' as layout,
    FALSE as norobot,
    'Plateforme de covoiturage solidaire et local de la commune de Barjac (48) et de la vallée du LOT.' as description,
    '/manifest.json' as manifest,
    -- Sur les pages de saisie d'aire : on ajoute Leaflet (embarqué) + le script de sélection sur carte
    CASE WHEN sqlpage.path() LIKE '/aires/form%' OR sqlpage.path() LIKE '/aires/aire_edit%' OR sqlpage.path() LIKE '/aires/demande%'
         THEN json_array('/js/app.js', '/js/pwa-notifications.js', '/js/password.js', '/js/adresse.js', '/js/geoloc.js', '/static/leaflet/leaflet.js', '/js/aire_point.js')
         ELSE json_array('/js/app.js', '/js/pwa-notifications.js', '/js/password.js', '/js/adresse.js', '/js/geoloc.js') END AS javascript,
    -- L'éditeur charge du code depuis esm.sh (tiers) : seulement sur les pages qui ont une zone de texte
    CASE WHEN sqlpage.path() LIKE '/suggestions/%' THEN '/js/rich_text_editor.js' ELSE '[]' END as javascript_module,
    -- Menu dynamique selon le profil utilisateur
    CASE 
        WHEN $group_id = 4 THEN json_array(
            json_object('link', '/index.sql', 'title', 'Tableau de bord', 'icon', 'clipboard-list'),
            json_object('title', 'Covoiturage', 'icon', 'car', 'submenu', json_array(
                json_object('link', '/trajet.sql', 'title', 'Proposer un trajet'),
                json_object('link', '/besoin.sql', 'title', 'Demander un trajet'),
                json_object('link', '/index.sql?tab=1', 'title', 'Carte des destinations'),
                json_object('link', '/index.sql?tab=3', 'title', 'Gérer mon covoiturage'),
                json_object('link', '/aires.sql', 'title', 'Aires de covoiturage'),
                json_object('link', '/bilan.sql', 'title', 'Bilan covoiturage')
            )),
            json_object('link', '/aide.sql', 'title', 'Aide', 'icon', 'help'),
            json_object('title', 'Comptes', 'icon', 'users-group', 'submenu', json_array(
                json_object('link', '/comptes/comptes.sql', 'title', 'Liste'),
                json_object('link', '/comptes/comptes_ajout.sql', 'title', 'Ajouter')
            )),
            json_object('title', 'Mon compte', 'icon', 'user', 'submenu', json_array(
                json_object('link', '/comptes/user.sql?tab=Mon profil', 'title', 'Mon Profil'),
                json_object('link', '/comptes/user.sql?tab=Mes préférences', 'title', 'Mes préférences'),
                json_object('link', '/comptes/user.sql?tab=Mes besoins', 'title', 'Mes besoins'),
                json_object('link', '/comptes/user.sql?tab=Mes kilomètres', 'title', 'Mes kilomètres'),
                json_object('link', '/comptes/logout.sql', 'title', 'Se déconnecter')
            ))
        )

        WHEN $group_id IN ('1', '2', '3') THEN json_array(
            json_object('link', '/index.sql', 'title', 'Tableau de bord', 'icon', 'clipboard-list'),
            json_object('title', 'Covoiturage', 'icon', 'car', 'submenu',
                CASE WHEN $group_id = '3' THEN json_array(
                    json_object('link', '/trajet.sql', 'title', 'Proposer un trajet'),
                    json_object('link', '/besoin.sql', 'title', 'Demander un trajet'),
                    json_object('link', '/index.sql?tab=1', 'title', 'Carte des destinations'),
                    json_object('link', '/aires/demande.sql', 'title', 'Demander un nouveau point de covoiturage'),
                    json_object('link', '/index.sql?tab=3', 'title', 'Gérer mon covoiturage'),
                    json_object('link', '/bilan.sql', 'title', 'Bilan covoiturage')
                ) ELSE json_array(
                    json_object('link', '/trajet.sql', 'title', 'Proposer un trajet'),
                    json_object('link', '/besoin.sql', 'title', 'Demander un trajet'),
                    json_object('link', '/index.sql?tab=1', 'title', 'Carte des destinations'),
                    json_object('link', '/aires/demande.sql', 'title', 'Demander un nouveau point de covoiturage'),
                    json_object('link', '/index.sql?tab=3', 'title', 'Gérer mon covoiturage')
                ) END
            ),
            json_object('link', '/aide.sql', 'title', 'Aide', 'icon', 'help'),
            json_object('title', 'Mon compte', 'icon', 'user', 'submenu', json_array(
                json_object('link', '/comptes/user.sql?tab=Mon profil', 'title', 'Mon Profil'),
                json_object('link', '/comptes/user.sql?tab=Mes préférences', 'title', 'Mes préférences'),
                json_object('link', '/comptes/user.sql?tab=Mes besoins', 'title', 'Mes besoins'),
                json_object('link', '/comptes/user.sql?tab=Ma boîte à idées', 'title', 'Ma boîte à idées'),
                json_object('link', '/comptes/user.sql?tab=Mes kilomètres', 'title', 'Mes kilomètres'),
                json_object('link', '/comptes/logout.sql', 'title', 'Se déconnecter')
            ))
        )

        ELSE json_array(
            json_object('link', '/aide.sql', 'title', 'Aide', 'icon', 'help'),
            json_object('title', 'Connexion', 'icon', 'lock', 'submenu', json_array(
                json_object('link', '/comptes/signin.sql', 'title', 'Se connecter'),
                json_object('link', '/comptes/create.sql', 'title', 'Créer un compte')
            ))
        )
    END AS menu_item;
