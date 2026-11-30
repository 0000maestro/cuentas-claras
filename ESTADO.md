# ESTADO — Cuentas Claras

_Última actualización: 30-11-2026 (Claude)._

## Qué es
App de auditoría financiera multi-cliente (https://cuentas-claras-7cm.pages.dev). Ver `README.md` para la estructura.
Primer cliente: César Petersen (Automotriz Petersen, GENIO, ABANAL y personal). El contexto del trabajo con César vive
en el repo `0000maestro/cesar-petersen` (carpeta `general/`).

## Cómo se publica
Cloudflare Pages conectado a este repo: **un push a `main` publica en producción**. Base: Supabase "Conciliation"
(`aunolkfukvcjsrbvbvzd`); las migraciones de `supabase/migrations/` se aplican a mano (pedir OK a Elí).

## Trabajo en curso
- **Rama `rol-subir-archivos` (sin publicar):** rol nuevo **"Ver y subir archivos"** (`uploader`): ve todo y puede
  subir cartolas, PDF, Excel y capturas, sin poder cambiar nada más. Migración `008_rol_subir_archivos.sql`
  **todavía NO aplicada** (necesita OK de Elí). Orden para publicar: 1) aplicar la migración 008,
  2) unir la rama a `main`, 3) pasar a César (org "Cesar Petersen") de `viewer` a `uploader`.

## Accesos (30-11-2026)
- Elí: owner. César: **viewer ("Solo ver")** desde el 30-11-2026; pasará a "Ver y subir archivos" cuando se publique la rama.

## No hacer
- No pasar Supabase a Pro ni gastar sin OK de Elí. No subir montos ni correos de
  clientes al repo.
