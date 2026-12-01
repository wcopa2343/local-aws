# SDD — Reestructura multi-proyecto + integración `aws-lambda` + Python 3.14

| Campo | Valor |
|---|---|
| ID | SDD-001 |
| Estado | ✅ Implementado (2026-11-17) — fases 1–6. Pendiente: `all.sh` por modos (ver [tasks.md](tasks.md)) |
| Fecha | 2026-11-17 |
| Commit base | `3ef3f62` |
| Autor | Abel Copa |

## Documentos

| Archivo | Contenido |
|---|---|
| [requirements.md](requirements.md) | Contexto verificado, objetivos, alcance y requisitos con criterios de aceptación |
| [design.md](design.md) | Diseño técnico: estructura, setup, build/deploy, Terraform |
| [decisions.md](decisions.md) | Decisiones (D1–D12) y su resolución |
| [resources.md](resources.md) | Inventario de recursos de Terraform: nombre actual y nombre propuesto (D10) |
| [tasks.md](tasks.md) | Plan de implementación por fases, con checklist |

## Flujo

1. Resolver las decisiones de `decisions.md`.
2. Actualizar `requirements.md` / `design.md` según las respuestas.
3. Aprobar el SDD → estado 🟢 Aprobado.
4. Implementar fase por fase según `tasks.md` (un commit por fase).
