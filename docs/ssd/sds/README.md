# SDD — Integración de `social-documents` (SDS) con `local-aws` (Floci)

| Campo | Valor |
|---|---|
| ID | SDD-002 |
| Estado | 🟡 Borrador — decisiones pendientes en [decisions.md](decisions.md) |
| Fecha | 2026-11-17 |
| Repo afectado | `set/social-documents` (local: `D:\index\PROJECTS-DH\DOODLE\BE_DOODLE\social-documents`) |
| Base | rama `develop` (`961a0922`, 3.11.8-rc.2) |
| Antecedente | MR !716 `config-aws-local` (Draft, desactualizado) |
| Depende de | [SDD-001](../restructure/README.md) (recursos de `local-aws`) |
| Autor | Abel Copa |

## Objetivo

Que cualquier desarrollador pueda levantar el SDS en su máquina usando los recursos AWS emulados por `local-aws` (Floci), **sin cuenta de AWS**, solo con el perfil `local` y un archivo `.env`.

## Documentos

| Archivo | Contenido |
|---|---|
| [requirements.md](requirements.md) | Contexto verificado (SDS actual y MR !716), alcance y requisitos con criterios de aceptación |
| [design.md](design.md) | Cambios en Java, `application.yml` y el `.env` de aws-local |
| [decisions.md](decisions.md) | Decisiones y su resolución |
| [tasks.md](tasks.md) | Plan de implementación por fases, con checklist |

## Flujo

1. Resolver las decisiones de `decisions.md`.
2. Aprobar el SDD → estado 🟢 Aprobado.
3. Implementar según `tasks.md` en el repo `social-documents`.
