# Here & Now

Prototype natif SwiftUI d’un guide de villes éditorial, centré sur l’exploration et les informations utiles.

## Lancer le projet

1. Ouvrir `CityGuide.xcodeproj` avec Xcode 26.4 ou plus récent.
2. Choisir un simulateur sous iOS 26.
3. Lancer la cible `CityGuide`.

L’application utilise uniquement les frameworks Apple. Les photos de démonstration sont chargées depuis Unsplash avec un fond coloré local comme solution de repli.

## Architecture

- `App` : composition, état observable et injection.
- `Models` : modèles de contenu, ville, lieu, parcours et sauvegarde.
- `Services` : protocoles indépendants des fournisseurs et implémentations mockées.
- `MockData` : données de prototype à valider avant production.
- `Features` : écrans regroupés par parcours produit.
- `Components` et `DesignSystem` : éléments SwiftUI réutilisables et tokens.

Le parcours principal reste indépendant de tout service de personnalisation externe.

## Backend data-driven

Le dossier [`supabase`](./supabase) contient le vertical Marrakech du backend :
schéma Postgres/PostGIS, contrôle éditorial, adapters Google Places et
OpenStreetMap, normalisation, déduplication, fonctions d’ingestion/refresh et API
publique.

L’app choisit automatiquement `RemoteCityRepository` si `CITY_API_BASE_URL` est
configuré. Sinon, elle conserve les repositories mockés. Les Views SwiftUI ne
dépendent d’aucun fournisseur externe et les réponses distantes disposent d’un
cache disque avec repli hors-ligne.

Le catalogue d’ingestion contient 100 villes. Seules les villes ayant terminé le
workflow éditorial sont publiées dans l’app.

Consulter [`supabase/README.md`](./supabase/README.md) pour le déploiement, les
règles de licence et le workflow éditorial.
