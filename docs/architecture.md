# Architecture de l'application Flutter

Ce document décrit l'application telle qu'elle sera sur `main` une fois fusionnées les PR du lot API et socle. La dernière section indique de quelle PR vient chaque classe.

## Couches

| Couche | Rôle | Classes |
|---|---|---|
| Interface | Affiche l'état et transmet les actions de l'utilisateur. | `HomeShell`, `SensorListPage`, `SensorDetailPage`, `CardAddressPage`, `HistoryPage` |
| État | Données d'un écran et transitions (chargement, échec, reprise). | `State` des widgets, par exemple `_SensorListPageState`, avec `RetryBackoff` |
| Dépôt | Donne des objets Dart à l'interface et cache le réseau. | `SensorRepository` et `HttpSensorRepository`, `decodeSensorList` |
| Accès réseau | Routes, délai de 3 s et erreurs typées. | `HttpSensorService`, `ApiClient`, `ApiException` |
| Stockage | Données conservées sur l'appareil. | `CardAddressStore`, `SnapshotStore` |

Chaque couche ne connaît que la couche du dessous, et au travers d'une interface quand elle doit être remplacée dans les tests. L'interface ne voit jamais `http.Client`, et le dépôt ne voit jamais un widget.

## Composition

Tout est assemblé dans `app/lib/main.dart`, puis transmis par constructeur :

```dart
TtgoApp(
  addressStore: PreferencesCardAddressStore(SharedPreferencesAsync()),
  repositoryFor: TtgoApp.httpRepositories(http.Client()),
  defaultAddress: TtgoApp.addressFromEnvironment(),
  // clock: DateTime.now par défaut
)
```

| Dépendance | Dans l'application | Dans les tests | Où |
|---|---|---|---|
| Client HTTP | `http.Client()` | `MockClient` de `package:http/testing.dart` | `main.dart`, `TtgoApp.httpRepositories` |
| Dépôt de capteurs | `HttpSensorRepository` créé pour chaque adresse | faux dépôt qui implémente `SensorRepository` | `app.dart` (`SensorRepositoryFactory`) |
| Adresse de la carte | `PreferencesCardAddressStore` | `MemoryCardAddressStore` | `config/card_address_store.dart` |
| Copie des mesures | `PreferencesSnapshotStore` | `MemorySnapshotStore` | `offline/snapshot_store.dart` |
| Horloge | `DateTime.now` | fonction qui renvoie une date fixe | `TtgoApp.clock`, puis `SensorListPage.now` |
| Délais de lecture | minuteries `Timer` | horloge simulée de `testWidgets` (`tester.pump(durée)`) | `SensorListPage`, `RetryBackoff` |

Tests qui remplacent ces dépendances :

- `test/app_test.dart` : stockage en mémoire, faux dépôt, horloge fixe, et parcours complet avec `MockClient` ;
- `test/api/api_client_test.dart` : `MockClient` pour les quatre catégories d'échec, et vrai client sur un port fermé ;
- `test/sensors/sensor_list_backoff_test.dart` : horloge simulée pour les délais de 5 à 30 s ;
- `test/config/` et `test/offline/` : `shared_preferences` en mémoire.

La fabrique `repositoryFor` crée un dépôt **par adresse**. Quand l'adresse change, `_AppRoot` crée un nouveau dépôt et un nouvel écran (`ValueKey(address)`), donc aucune mesure de l'ancienne carte ne reste affichée.

## Choix de la gestion d'état

L'état est **local à l'écran qui l'affiche** (`StatefulWidget` et `setState`), et les dépendances arrivent **par constructeur**. Aucune bibliothèque d'état (Provider, Riverpod, Bloc) n'est utilisée.

- **Pourquoi.** Chaque écran possède ses propres données : la liste gère le chargement, l'échec et la reprise, l'écran d'adresse gère la saisie. Aucune donnée n'est aujourd'hui partagée entre deux écrans. L'injection par constructeur suffit pour remplacer le réseau, le stockage et l'horloge dans les tests, sans dépendance supplémentaire ni code de configuration.
- **Limite connue.** La LED, le seuil et le mode auto seront affichés sur plusieurs écrans, et l'état confirmé par la carte devra être le même partout (L01, L06). Il faudra alors un objet partagé au-dessus de `HomeShell`, par exemple un `ChangeNotifier` transmis aux écrans LED et seuil. Cette décision revient à L01.

## Diagramme de classes

```mermaid
classDiagram
  direction LR

  class TtgoApp {
    +CardAddressStore addressStore
    +SensorRepositoryFactory repositoryFor
    +Uri? defaultAddress
    +DateTime Function() clock
    +httpRepositories(http.Client)$
    +addressFromEnvironment()$ Uri?
  }
  class _AppRoot {
    -Uri? _address
    -SensorRepository? _repository
    -_changeAddress()
  }
  class HomeShell {
    +Widget measures
  }
  class SensorListPage {
    +SensorRepository repository
    +Duration refreshPeriod
    +Duration maxRetryDelay
    +DateTime Function() now
  }
  class _SensorListPageState {
    -List~SensorReading~? _sensors
    -bool _loading
    -bool _failed
    -Timer? _timer
    -_refresh()
  }
  class RetryBackoff {
    +Duration normal
    +Duration max
    +nextDelay Duration
    +recordFailure()
    +recordSuccess()
  }
  class CardAddressPage
  class SensorDetailPage

  class SensorRepository {
    <<interface>>
    +fetchSensors() Future~List~SensorReading~~
  }
  class HttpSensorRepository
  class HttpSensorService {
    +fetchSensors() Future~Object?~
  }
  class ApiClient {
    +http.Client client
    +Uri baseUri
    +Duration timeout
    +getJson(path) Future~Object?~
    +postJson(path, body) Future~Object?~
  }
  class ApiException {
    <<sealed>>
  }
  class SensorReading {
    +int id
    +String name
    +String type
    +String unit
    +double? value
    +int uptimeMs
  }

  class CardAddressStore {
    <<interface>>
    +load() Future~Uri?~
    +save(Uri)
  }
  class PreferencesCardAddressStore
  class SnapshotStore {
    <<interface>>
    +load(Uri) Future~MeasurementSnapshot?~
    +save(Uri, MeasurementSnapshot)
  }
  class PreferencesSnapshotStore
  class MeasurementSnapshot {
    +List~SensorReading~ readings
    +DateTime savedAt
  }

  TtgoApp --> _AppRoot
  _AppRoot --> HomeShell
  _AppRoot --> CardAddressPage
  _AppRoot ..> CardAddressStore : lit l'adresse
  HomeShell --> SensorListPage : measures
  SensorListPage --> _SensorListPageState
  _SensorListPageState --> RetryBackoff
  _SensorListPageState ..> SensorRepository : fetchSensors()
  _SensorListPageState ..> SensorDetailPage : ouvre
  CardAddressPage ..> CardAddressStore : save()
  SensorRepository <|.. HttpSensorRepository
  HttpSensorRepository --> HttpSensorService
  HttpSensorRepository ..> SensorReading : decodeSensorList()
  HttpSensorService --> ApiClient
  ApiClient ..> ApiException : lève
  CardAddressStore <|.. PreferencesCardAddressStore
  SnapshotStore <|.. PreferencesSnapshotStore
  SnapshotStore ..> MeasurementSnapshot
  MeasurementSnapshot --> SensorReading
```

`SnapshotStore` n'est pas encore relié à un écran : le branchement du démarrage hors ligne relève de D03. `HistoryPage` et `SensorHistory` existent mais ne sont pas encore affichés par `HomeShell`, qui montre un écran provisoire pour l'onglet Historique.

## Séquence · lecture des capteurs et nouvelle tentative

```mermaid
sequenceDiagram
  autonumber
  participant S as _SensorListPageState
  participant B as RetryBackoff
  participant R as HttpSensorRepository
  participant H as HttpSensorService
  participant C as ApiClient
  participant T as TTGO

  S->>R: fetchSensors()
  R->>H: fetchSensors()
  H->>C: getJson('/api/sensors')
  C->>T: GET /api/sensors (délai 3 s)
  alt réponse 200
    T-->>C: {"sensors": [...]}
    C-->>H: JSON décodé
    H-->>R: Object?
    R-->>S: List<SensorReading> (decodeSensorList)
    S->>B: recordSuccess()
    S->>S: setState : valeurs, « Mis à jour à … »
  else carte injoignable, délai, statut ou contenu invalide
    C-->>S: ApiException
    S->>B: recordFailure()
    S->>S: setState : valeurs gardées, « Données anciennes »
  end
  S->>B: nextDelay
  B-->>S: 5 s, ou 10, 20, 30 s après des échecs
  S->>S: Timer(nextDelay, _refresh)
```

## Séquence · commande LED (provisoire)

Les classes LED n'existent pas encore : elles seront définies par L01 et L02, et la gestion de la commande en cours par L03. La séquence ci-dessous suit le contrat (`api/contrat.md`) et `ApiClient`. Les participants marqués « à créer » sont **provisoires** et seront remplacés par les noms réels, puis le diagramme sera comparé au code.

```mermaid
sequenceDiagram
  autonumber
  participant E as Écran LED (à créer, L03)
  participant D as Dépôt LED (à créer, L02)
  participant C as ApiClient
  participant T as TTGO

  E->>E: état « en cours », bouton désactivé (pas de double envoi)
  E->>D: commande toggle
  D->>C: postJson('/api/led', {"state": "toggle"})
  C->>T: POST /api/led
  alt 200
    T-->>C: {"state":"ON","color":"GREEN","mode":"MANUAL"}
    C-->>D: JSON décodé
    D-->>E: état LED confirmé
    E->>E: affiche l'état confirmé et le mode MANUAL
  else 400 ou transport
    C-->>E: HttpStatusException ou TransportException
    E->>E: message d'erreur, dernier état confirmé gardé
  else délai dépassé
    C-->>E: ApiTimeoutException
    E->>D: relire l'état (GET /api/led), sans renvoyer toggle
  end
```

## Provenance des classes

| Classe | Fichier | PR |
|---|---|---|
| `SensorReading`, `SensorRepository`, `HttpSensorRepository` | `sensors/` | #49, #50 (fusionnées) |
| `SensorListPage`, `SensorDetailPage`, `HomeShell`, `HistoryPage`, `SensorHistory` | `sensors/`, `navigation/`, `history/` | #51 à #57 (fusionnées) |
| `decodeSensorList`, `ApiDecodingException` | `sensors/sensor_decoder.dart`, `api/api_exception.dart` | #60 |
| `ApiClient`, `ApiException` et ses catégories | `api/` | #61 |
| `parseCardAddress`, `CardAddressStore`, `CardAddressPage` | `config/` | #64 |
| `TtgoApp`, `_AppRoot` | `app.dart`, `main.dart` | #65, horloge injectée dans cette PR |
| `MeasurementSnapshot`, `SnapshotStore` | `offline/` | #66 |
| `RetryBackoff`, minuterie de `SensorListPage` | `sensors/retry_backoff.dart` | #67 |
