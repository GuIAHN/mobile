# Arquitectura del Proyecto

## Contexto

App móvil en **Flutter** que consume una **API REST externa** (NestJS + PostgreSQL).

> ⚠️ Esta app **NO contiene lógica de servidor ni base de datos**.
> Solo hace solicitudes HTTP a la API, gestiona estado y renderiza la UI.
> Toda la persistencia real vive en el backend; aquí se almacenan las credenciales de forma segura y preferencias locales aisladas por cuenta, como el vendedor de este teléfono. Estas preferencias no sustituyen datos del servidor.

## Stack

| Área         | Librería              |
|--------------|-----------------------|
| Estado       | `flutter_riverpod`    |
| HTTP         | `dio`                 |
| Navegación   | `go_router`           |
| Tokens       | `flutter_secure_storage` |
| Errores      | `dartz` (Either)      |
| Comparación  | `equatable`           |

## Arquitectura: Clean Architecture (feature-first)

Cada feature se divide en 3 capas:

```
presentation  ──►  domain  ◄──  data
```

### Regla de dependencias (NUNCA romper)
- `presentation` → puede usar `domain`.
- `data` → puede usar `domain`.
- `domain` → **no depende de nada** (ni Flutter, ni Dio, ni data).
- Una feature **NO importa** archivos de otra feature. Lo compartido va en `core/` o `shared/`.

### Responsabilidad de cada capa

| Capa            | Qué contiene | Conoce HTTP/JSON? | Conoce Flutter? |
|-----------------|--------------|-------------------|-----------------|
| `data/`         | Solicitudes a la API, models con `fromJson` | ✅ Sí | ❌ No |
| `domain/`       | Reglas de negocio, entities, contratos | ❌ No | ❌ No |
| `presentation/` | Pantallas, widgets, estado (providers) | ❌ No | ✅ Sí |

### Flujo de datos

```
Page → Provider → UseCase → Repository (contrato) → RepositoryImpl → RemoteDataSource → 🌐 API
```

## Estructura de carpetas

```
lib/
├── main.dart
├── app.dart
│
├── core/                  # Código transversal (implementado)
│   ├── config/            # env.dart, app_config.dart
│   ├── theme/             # colores, tipografía, espaciados ("CSS" global)
│   ├── network/           # dio_client, endpoints, interceptors
│   ├── error/             # failures, exceptions, error_mapper
│   ├── router/            # go_router
│   ├── storage/           # secure_storage (tokens)
│   └── utils/             # validators, formatters, extensions
│
├── shared/
│   └── widgets/           # Componentes reutilizables en TODA la app
│
└── features/              # Cada módulo de negocio (3 capas)
    └── <feature>/
        ├── data/
        │   ├── datasources/   # Llamadas HTTP a la API
        │   ├── models/        # fromJson / toJson
        │   └── repositories/  # Implementación del contrato
        ├── domain/
        │   ├── entities/      # Objetos de negocio limpios
        │   ├── repositories/  # Contratos (abstract)
        │   └── usecases/      # Casos de uso
        └── presentation/
            ├── pages/         # Pantallas completas
            ├── widgets/       # Componentes de esta feature
            └── providers/     # Estado (Riverpod)
```

## Convenciones

- **Archivos:** `snake_case.dart`
- **Clases:** `PascalCase`
- **Models vs Entities:** los `models` (data) tienen `fromJson`/`toJson` y conocen la API. Las `entities` (domain) son objetos limpios sin saber nada de JSON.
- **UI = Widgets.** No hay HTML/CSS. Los estilos globales viven en `core/theme/`.
- **Componente reutilizable en varias features** → `shared/widgets/`.
- **Componente de una sola feature** → `features/<feature>/presentation/widgets/`.

## Composición entre features

### Fronteras globales verificadas

La composición de las pestañas principales vive en
`core/composition/app_home_shell.dart`; la página de cuenta que reúne datos de
auth, garage, reputación y configuración del proveedor vive en
`core/composition/account_profile_page.dart`. Estos archivos son puntos de
composición de la app, no implementaciones de datos ni casos de uso.

Los widgets de selección de vehículos y sus consultas reutilizadas están en
`shared/vehicles/`; los catálogos comunes de registro y búsqueda están en
`shared/catalog/`. Las entidades compartidas `User`, `AccountProfiles`,
`CarModel`, `PendingReview` y `Promo` viven en `core/domain/entities/`.
Los archivos conservados en ubicaciones anteriores solo mantienen compatibilidad
de importación con la implementación canónica; no duplican estado ni lógica.

Los bindings de infraestructura están en `core/di/`. Presentación consume casos
de uso y contratos de sesión (`AccountStorage`, `SessionLifecycle`,
`AccountActions`), sin importar clientes de red ni plugins de persistencia.
Las operaciones de memoria local pasan por sus casos de uso. Las lecturas de
sesión compartidas se componen con auth en la raíz y conservan la misma cuenta.

Las features emiten intenciones tipadas mediante `shared/refresh/` para recargar
datos de otra capacidad. `AppDataRefreshIntegration`, instalado dentro del
`ProfileDataScope`, vincula esas intenciones con los providers concretos.
No consulta APIs al instalarse, no mezcla perfiles y agrupa cada refresco para
evitar repetir invalidaciones. Una feature no invalida providers de otra.

`test/architecture/project_boundaries_test.dart` comprueba todas las features y
módulos compartidos sin listas de excepciones. Junto con la prueba transitiva
de dominio, impide imports cruzados, infraestructura en presentación, acceso
directo a repositorios y referencias internas inexistentes. El inventario se
regenera con `python3 tool/audit_architecture.py --check`; devuelve error si
reaparece un hallazgo.

Cuando una pantalla integra capacidades de otra feature, depende de un contrato
en `shared/`; no importa sus widgets, providers o repositorios directamente.
El contrato compartido tampoco importa features. La composición concreta se
realiza en la raíz de la aplicación y de navegación (`app.dart`,
`core/composition/` y `core/router/app_router.dart`). Los bindings de
infraestructura compartida se declaran en `core/di/`.

En el detalle de proveedores, `home` usa `ProviderFeedbackScope`, definido en
`shared/provider_feedback/`. El router instala `ProviderFeedbackIntegration`,
que pertenece a `reviews` y proporciona los widgets de reseñas y la acción de
registrar contacto. El registro sigue `Provider → UseCase → Repository`.

La prueba `test/architecture/provider_detail_boundaries_test.dart` protege este
límite y evita esconder una dependencia entre features dentro del contrato.

### Alta y cambio de perfiles

El alta usa `ProfileCreationController → CreateSecondProfileUseCase →
ProfilesRepository → ProfilesRepositoryImpl → ProfilesRemoteDataSource`.
El caso de uso valida el borrador y consulta los perfiles antes de crear para
recuperar reintentos ambiguos sin duplicar el alta. Crear no cambia el perfil
activo; la transición explícita usa sus propios casos de uso y conserva la
coordinación de credenciales y aislamiento de datos.

El formulario consume `shared/profile_setup/ProfileSetupScope`. La raíz instala
`ProfileSetupIntegration` para componer los selectores de catálogos y marcas.
Los selectores compartidos usan `CatalogSelectionScope` y las entidades comunes
`Brand`, `Category` y `CategoryNode` de `core/domain/entities`. La raíz provee
las capacidades de forma diferida; instalar el scope no inicia consultas.
Los bindings de auth y chat viven en `core/di`, con exports compatibles desde
sus providers de presentación. Las consultas de chat pasan por casos de uso.
El contrato compartido no importa features. La navegación de notificaciones
entre perfiles se coordina en `core/notifications/`; la consulta de conversación
pasa por un caso de uso de chat y su repositorio.

Las cargas de fotos de solicitudes y ofertas comparten contratos y casos de uso
en `shared/photos/domain/`, implementaciones en `shared/photos/data/` y adaptadores
de estado en `shared/photos/presentation/`. Los widgets reciben una operación de
carga mediante Provider; no acceden al cliente HTTP.

`test/architecture/profile_flow_boundaries_test.dart` protege los límites del
flujo nuevo. Estas pruebas tienen un alcance explícito: no certifican que todos
los componentes anteriores del repositorio cumplan las reglas.

### Reseñas de perfiles de una cuenta

`ReviewTarget` identifica el usuario receptor y `ReviewTargetProfile`, sin
inferir el perfil de reputación a partir del rol del visitante. Los contratos
compartidos y las rutas conservan ese objetivo. Listas, paginación y valoración
propia usan claves con el perfil, además de la compra cuando corresponde.
Las lecturas pasan por `GetReviewsUseCase` / `GetMyReviewUseCase`, repositorio y
datasource; los bindings de reseñas están en `core/di/review_dependencies.dart`.
El datasource envía los filtros admitidos por el backend. Crear una valoración
conserva la identidad de compra o proveedor y las validaciones del servidor.

### Vendedores internos de tienda

`store_sellers` mantiene entidades, casos de uso, repositorio, datasources y
presentación separados. La identidad compartida `StoreSeller` y su modelo viven
en `core/` porque también forman parte de `myOffer` y del historial de ventas.
Los bindings de infraestructura están en `core/di/store_sellers_dependencies.dart`.

Auth y chat consumen `StoreSellersScope` en `shared/`; la raíz instala los widgets
con `StoreSellersIntegration`. Las features no se importan entre sí en este flujo.
La selección local sigue `Provider → SelectedSellerUseCase → Repository →
SellerSelectionLocalDataSource → SecureStorage`, con clave por cuenta y tienda.
Solo se resuelve con tienda activa, aprobada y cuenta activa. Logout elimina
estas preferencias; cambiar a Taller las deja inactivas y conserva la elección
de Tienda. Una selección tardía no se guarda después de cambiar de contexto.

`CreateQuoteUseCase` depende del puerto compartido `OfferSellerSelection`,
resuelto en la raíz. Añade el vendedor al crear la consulta INQUIRY; editar una
cotización no cambia esa asignación. Un rechazo por vendedor no disponible
limpia la preferencia correspondiente y devuelve el error sin repetir el POST.
La reasignación explícita pasa por `AssignOfferSellerUseCase`; el servidor
controla el bloqueo tras comprar y recibe `sellerId: null` para desasignar.
Las vistas del consumidor no componen los controles de vendedor interno.

`test/architecture/store_sellers_boundaries_test.dart` protege las capas y los
contratos nuevos. Esto no modifica la deuda de arquitectura heredada.

---

# Plantilla de una Feature (MOLDE OBLIGATORIO)

> Toda feature nueva debe seguir EXACTAMENTE estos archivos.
> Ejemplo con `vehicles`. Copiar y adaptar para cada módulo.

### `domain/entities/vehicle.dart`
```dart
import 'package:equatable/equatable.dart';

class Vehicle extends Equatable {
  final String id;
  final String brand;
  final String model;
  final int year;

  const Vehicle({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
  });

  @override
  List<Object?> get props => [id, brand, model, year];
}
```

### `domain/repositories/vehicle_repository.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/vehicle.dart';

abstract class VehicleRepository {
  Future<Either<Failure, List<Vehicle>>> getVehicles();
}
```

### `domain/usecases/get_vehicles_usecase.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/vehicle.dart';
import '../repositories/vehicle_repository.dart';

class GetVehiclesUseCase {
  final VehicleRepository repository;
  GetVehiclesUseCase(this.repository);

  Future<Either<Failure, List<Vehicle>>> call() => repository.getVehicles();
}
```

### `data/models/vehicle_model.dart`
```dart
import '../../domain/entities/vehicle.dart';

class VehicleModel extends Vehicle {
  const VehicleModel({
    required super.id,
    required super.brand,
    required super.model,
    required super.year,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      year: json['year'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'brand': brand,
        'model': model,
        'year': year,
      };
}
```

### `data/datasources/vehicle_remote_datasource.dart`
```dart
import 'package:dio/dio.dart';
import '../models/vehicle_model.dart';

class VehicleRemoteDataSource {
  final Dio dio;
  VehicleRemoteDataSource(this.dio);

  Future<List<VehicleModel>> getVehicles() async {
    final response = await dio.get('/vehicles'); // 🌐 solicitud a la API
    return (response.data as List)
        .map((json) => VehicleModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
```

### `data/repositories/vehicle_repository_impl.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../datasources/vehicle_remote_datasource.dart';

class VehicleRepositoryImpl implements VehicleRepository {
  final VehicleRemoteDataSource remoteDataSource;
  VehicleRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<Vehicle>>> getVehicles() async {
    try {
      final vehicles = await remoteDataSource.getVehicles();
      return Right(vehicles);
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }
}
```

### `presentation/providers/vehicles_provider.dart`
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/usecases/get_vehicles_usecase.dart';

final vehiclesProvider =
    FutureProvider.autoDispose<List<Vehicle>>((ref) async {
  final usecase = ref.watch(getVehiclesUseCaseProvider);
  final result = await usecase();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (vehicles) => vehicles,
  );
});
```

### `presentation/pages/vehicles_list_page.dart`
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/vehicle_card.dart';
import '../providers/vehicles_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import '../../../../shared/widgets/error_view.dart';

class VehiclesListPage extends ConsumerWidget {
  const VehiclesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(vehiclesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Vehículos')),
      body: state.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: e.toString()),
        data: (vehicles) => ListView.builder(
          itemCount: vehicles.length,
          itemBuilder: (_, i) => VehicleCard(vehicle: vehicles[i]),
        ),
      ),
    );
  }
}
```
