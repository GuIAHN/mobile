# Inventario global de arquitectura

Barrido reproducible de **554 archivos Dart** en `lib/`, sin exclusiones por feature ni listas de excepciones. Ejecutar `python3 tool/audit_architecture.py` para actualizarlo. Incluye imports y exports internos y rastreo transitivo de domain. Los puntos de composición en `core/` pueden importar features; no se clasifican por ello como infracciones.

Este inventario verifica dependencias y ubicaciones de serialización. No certifica comportamiento en dispositivos, accesibilidad visual completa, seguridad del servidor, rendimiento ni cobertura total. Los casos marcados como revisión manual requieren inspección; una suite aprobada no elimina estos hallazgos.

| Regla | Referencias | Archivos |
|---|---:|---:|
| Dependencias entre features | 0 | 0 |
| Infraestructura importada desde presentation | 0 | 0 |
| Dependencias prohibidas en domain | 0 | 0 |
| Dependencia indirecta prohibida en domain | 0 | 0 |
| Flutter importado desde data | 0 | 0 |
| Shared depende de features | 0 | 0 |
| JSON en domain | 0 | 0 |
| JSON en presentation (revisión manual) | 0 | 0 |
| Referencias internas inexistentes | 0 | 0 |
| Core hacia features fuera de composición (revisión manual) | 0 | 0 |
| Invocaciones de repositorio en presentation (revisión manual) | 0 | 0 |

## Dependencias entre features

Sin hallazgos.

## Infraestructura importada desde presentation

Sin hallazgos.

## Dependencias prohibidas en domain

Sin hallazgos.

## Dependencia indirecta prohibida en domain

Sin hallazgos.

## Flutter importado desde data

Sin hallazgos.

## Shared depende de features

Sin hallazgos.

## JSON en domain

Sin hallazgos.

## JSON en presentation (revisión manual)

Sin hallazgos.

## Referencias internas inexistentes

Sin hallazgos.

## Core hacia features fuera de composición (revisión manual)

Sin hallazgos.

## Invocaciones de repositorio en presentation (revisión manual)

Sin hallazgos.
