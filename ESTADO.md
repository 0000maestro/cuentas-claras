# ESTADO — Cuentas Claras

_Última actualización: 30-11-2026 (Claude)._

## Qué es
App de auditoría financiera multi-cliente (https://cuentas-claras-7cm.pages.dev). Ver `README.md` para la estructura.
Primer cliente: César Petersen (Automotriz Petersen, GENIO, ABANAL y personal). El contexto del trabajo con César vive
en el repo `0000maestro/cesar-petersen` (carpeta `general/`).

## Cómo se publica
Cloudflare Pages conectado a este repo: **un push a `main` publica en producción**. Base: Supabase "Conciliation"
(`aunolkfukvcjsrbvbvzd`); las migraciones de `supabase/migrations/` se aplican a mano (pedir OK a Elí).

## Roles (desde el 30-11-2026)
| Rol | Quién | Qué puede |
|---|---|---|
| `owner` | Elí | Todo. |
| `admin` | — | Todo (asesor). |
| `client` ("Cliente") | César | Ve todo, **sube** cartolas/PDF/Excel/capturas y **ordena** su plata: movimientos, categorías, reglas, costos recurrentes, deudas, cuentas, empresas y ahorros. **No** puede: dar/quitar accesos, cambiar el acuerdo, cambiar el % o el monto de la comisión ni marcarla pagada, ni borrar movimientos, cargas, ahorros u operaciones (rastro de auditoría). Sí puede aceptar el acuerdo. |
| `viewer` ("Solo ver") | — | Solo mira. |

- Migración `008_rol_cliente.sql` (aplicada el 30-11-2026 con OK de Elí): `can_edit_org` incluye `client`;
  `can_admin_org` (owner/admin) para accesos, acuerdo y borrados; trigger `savings_commission_guard` protege la comisión.
- Probado contra la base simulando a César (todo se deshizo al final): ve 340 movimientos, edita, crea reglas, sube;
  no borra movimientos, no ve invitaciones, no cambia la comisión; `verify_savings` funciona tras sus cargas.

## No hacer
- No pasar Supabase a Pro ni gastar sin OK de Elí. No subir montos ni correos de
  clientes al repo.
