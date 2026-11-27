# AXIOM V2 — Installation et synchronisation

## Ce que contient le dossier
- `index.html` : interface originale V1, fonctionnalités conservées, panneau compte ajouté.
- `cloud.js` : connexion, synchronisation, file d’attente locale et résolution des conflits.
- `schema.sql` : table privée et fonction SQL de synchronisation.
- `config.js` : les deux paramètres publics à renseigner.
- `sw.js`, `manifest.webmanifest`, icônes : application installable et cache hors connexion.

La V2 fonctionne immédiatement en mode local, mais **le cloud ne peut fonctionner qu’après configuration et déploiement**. Aucun compte n'a été créé ni aucun serveur activé pour vous.

## 1 — Créer le serveur Supabase
1. Aller sur https://supabase.com/dashboard et créer un projet (nom conseillé : `axiom-mpsi`). Choisir une région européenne si disponible. Conserver le mot de passe de la base dans un gestionnaire de mots de passe.
2. Dans SQL Editor, créer une nouvelle requête. Copier tout `schema.sql`, puis Run. Le SQL crée la table, active Row Level Security et limite les opérations aux lignes du compte authentifié. Ne pas désactiver ces protections.
3. Dans Connect / Project Settings / API Keys, copier l’URL du projet (`https://...supabase.co`) et la clé **Publishable** (`sb_publishable_...`) ou l’ancienne clé publique `anon`. Modifier `config.js` ainsi :

```js
window.AXIOM_CONFIG = {
  url: 'https://VOTRE-PROJET.supabase.co',
  publishableKey: 'sb_publishable_VOTRE_CLE'
};
```

Ne jamais utiliser de clé `service_role`, `sb_secret_...`, de mot de passe SQL ni de token personnel dans le site. La clé publique est prévue pour le navigateur ; l’autorisation réelle provient de la connexion et des politiques SQL.

## 2 — Publier sur GitHub Pages
1. Créer un dépôt GitHub nommé `axiom`. Un dépôt public est possible : **seul le code doit y figurer**. N’y déposer ni historique JSON, ni sauvegarde, ni mot de passe. Les données utilisateur sont chez Supabase, pas dans GitHub.
2. Décompresser le ZIP. Ajouter les fichiers du dossier `AXIOM_V2` à la racine du dépôt (le fichier `index.html` doit être à la racine, pas dans un sous-dossier). Inclure `.nojekyll` si l’interface de dépôt le permet.
3. Dans Settings → Pages, choisir Deploy from a branch, branche `main`, dossier `/ (root)`, puis Save.
4. Copier l’adresse HTTPS affichée par GitHub Pages, généralement `https://VOTRE-PSEUDO.github.io/axiom/`.
5. Dans Supabase → Authentication → URL Configuration, définir cette adresse comme Site URL et l’ajouter aux Redirect URLs. Ajouter aussi `https://VOTRE-PSEUDO.github.io/axiom/index.html` comme URL de redirection exacte. Conserver le fournisseur Email activé. Créer le compte avec une adresse e-mail accessible, confirmer le lien si nécessaire. Pour un usage durable, vérifier la configuration d’envoi d’e-mails/SMTP, les quotas et les conditions du plan choisi.

## 3 — Importer et vérifier
1. Ouvrir le site HTTPS, aller dans Données, cliquer sur Créer un compte puis se connecter après confirmation. Ne pas utiliser une adresse `file://` pour le cloud.
2. Attendre « Synchronisé ». Importer ensuite le fichier de restauration JSON ou un export V1 dans Données → Importer JSON. Si des séances locales sont accessibles sur le même site, le bouton « Fusionner les séances locales » permet de les transférer explicitement. Les sauvegardes de l’ancien fichier `file://` doivent généralement être exportées puis importées.
3. Attendre « Synchronisé », avec 0 modification en attente. Ouvrir l’adresse HTTPS identique sur un deuxième appareil et se connecter au même compte. Vérifier les totaux et l’objectif.
4. Test conseillé : créer une séance fictive de 1 minute sur l’iPhone, constater sa présence sur le Mac, la modifier sur le Mac, constater le changement sur l’iPhone, puis la supprimer. Tester ensuite hors connexion après une première visite en ligne et un rechargement en ligne ; reconnecter et vérifier la confirmation serveur.

## 4 — Utilisation quotidienne
- Synchronisation automatique après chaque modification, toutes les 15 secondes quand la page est visible, et au retour au premier plan / d’Internet. Le bouton Synchroniser maintenant force une tentative.
- Une séance est une ligne indépendante. L’objectif hebdomadaire est aussi synchronisé. Une panne de réseau ne transforme jamais une liste vide locale en suppression globale. Les suppressions explicites produisent des tombstones synchronisés. Une modification concurrente d'une même ligne est détectée et nécessite un choix dans Données. Les opérations répétées après une réponse perdue sont idempotentes si leur version est inchangée.
- Les données en attente restent dans le stockage local du compte. L’app ne garantit pas leur conservation si le navigateur supprime ce stockage avant confirmation serveur. Le mode hors connexion nécessite une première visite en ligne, le cache du site et du SDK, et une session précédemment établie sur l’appareil. La réauthentification peut nécessiter Internet. Sur iPhone : Safari → Partager → Sur l’écran d’accueil (selon version). Utiliser un seul onglet actif par navigateur : les modifications simultanées dans plusieurs onglets du même profil ne sont pas garanties.
- Exporter le JSON au moins chaque semaine vers iCloud Drive ou un autre emplacement indépendant. La synchronisation n’est pas une sauvegarde contre une suppression volontaire ou un incident serveur ; vérifier les modalités de sauvegarde et de restauration Supabase de votre offre.
- Pour la confidentialité sur un appareil partagé, se déconnecter, exporter les modifications non synchronisées avant d’effacer les données du site. Le cache local n’est pas chiffré par AXIOM.
- Pour modifier le code, mettre à jour le dépôt GitHub ; ne pas changer le projet Supabase ni l’URL d’hébergement sans migration. Pour modifier le service worker, incrémenter son nom de cache.

## Vérification
L’application a été construite en conservant le HTML et les fonctions V1. La connexion réelle et les politiques SQL doivent être validées sur votre projet Supabase après installation ; un serveur fictif ne remplace pas un test de production.

Documentation : https://supabase.com/docs/reference/javascript/auth-signinwithpassword · https://supabase.com/docs/guides/getting-started/api-keys · https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site
