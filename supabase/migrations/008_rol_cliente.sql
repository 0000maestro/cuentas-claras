-- =====================================================================
-- Rol "client" = "Cliente" (30-nov-2026, con OK de Elí)
--
-- El cliente (ej.: César) es quien mejor entiende su plata: ve todo, sube
-- cartolas/PDF/Excel/capturas y ordena (movimientos, categorías, reglas,
-- costos recurrentes, deudas, cuentas, empresas y ahorros).
-- Quedan solo para owner/admin (Elí):
--   · dar y quitar accesos (invitaciones),
--   · crear o cambiar el acuerdo de ahorro compartido (el cliente sí puede aceptarlo),
--   · el % y el monto de la comisión, y marcarla pagada,
--   · borrar movimientos, cargas, ahorros y sus operaciones (rastro de auditoría).
-- =====================================================================

alter table public.memberships drop constraint if exists memberships_role_check;
alter table public.memberships add constraint memberships_role_check
  check (role in ('owner','admin','client','viewer'));
alter table public.org_invites drop constraint if exists org_invites_role_check;
alter table public.org_invites add constraint org_invites_role_check
  check (role in ('owner','admin','client','viewer'));

-- "Editar" ahora incluye al cliente (todas las políticas y funciones que usan can_edit_org lo toman solo).
create or replace function private.can_edit_org(p_org uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists (
    select 1 from public.memberships m
    where m.org_id = p_org and m.user_id = (select auth.uid()) and m.role in ('owner','admin','client')
  );
$$;

-- "Administrar" = solo owner/admin.
create or replace function private.can_admin_org(p_org uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists (
    select 1 from public.memberships m
    where m.org_id = p_org and m.user_id = (select auth.uid()) and m.role in ('owner','admin')
  );
$$;
grant execute on function private.can_admin_org(uuid) to authenticated;

-- Accesos
drop policy if exists invites_select on public.org_invites;
drop policy if exists invites_write on public.org_invites;
drop policy if exists invites_delete on public.org_invites;
create policy invites_select on public.org_invites for select to authenticated using ((select private.can_admin_org(org_id)));
create policy invites_write on public.org_invites for insert to authenticated with check ((select private.can_admin_org(org_id)));
create policy invites_delete on public.org_invites for delete to authenticated using ((select private.can_admin_org(org_id)));

-- Acuerdo
drop policy if exists agreements_insert on public.agreements;
drop policy if exists agreements_update on public.agreements;
drop policy if exists agreements_delete on public.agreements;
create policy agreements_insert on public.agreements for insert to authenticated with check ((select private.can_admin_org(org_id)));
create policy agreements_update on public.agreements for update to authenticated
  using ((select private.can_admin_org(org_id))) with check ((select private.can_admin_org(org_id)));
create policy agreements_delete on public.agreements for delete to authenticated using ((select private.can_admin_org(org_id)));

-- Borrar lo que es rastro de auditoría
do $$
declare t text;
begin
  foreach t in array array['transactions','imports','savings_events','process_operations'] loop
    execute format('drop policy if exists %I_delete on public.%I', t, t);
    execute format('create policy %I_delete on public.%I for delete to authenticated using ((select private.can_admin_org(org_id)))', t, t);
  end loop;
end $$;

-- La comisión la maneja solo Elí. El cliente puede registrar y ordenar ahorros, pero no cambiar
-- el % ni el monto de la comisión, ni marcarla pagada. verify_savings (que corre tras cada carga)
-- sí puede fijar el monto calculado (ahorro × %), aunque la carga la haga el cliente.
create or replace function private.savings_commission_guard()
returns trigger language plpgsql security definer set search_path to ''
as $$
declare v_pct numeric;
begin
  if private.can_admin_org(new.org_id) then return new; end if;
  if tg_op = 'INSERT' then
    select commission_pct into v_pct from public.agreements
     where org_id = new.org_id and kind = 'ahorro_compartido' order by created_at desc limit 1;
    new.commission_pct := coalesce(v_pct, 50);
    new.commission_amount := null;
    new.commission_status := 'pendiente';
    return new;
  end if;
  if new.commission_pct is distinct from old.commission_pct
     or new.agreement_id is distinct from old.agreement_id then
    raise exception 'La comisión solo la cambia Elí.';
  end if;
  if new.commission_status is distinct from old.commission_status
     and (new.commission_status in ('pagada','anulada') or old.commission_status in ('pagada','anulada')) then
    raise exception 'Solo Elí marca la comisión como pagada o anulada.';
  end if;
  if new.commission_amount is distinct from old.commission_amount
     and new.commission_amount is distinct from round(coalesce(new.monthly_saving, 0) * new.commission_pct / 100, 0) then
    raise exception 'El monto de la comisión se calcula solo (ahorro × %%).';
  end if;
  return new;
end $$;

drop trigger if exists savings_commission_guard on public.savings_events;
create trigger savings_commission_guard
  before insert or update on public.savings_events
  for each row execute function private.savings_commission_guard();
