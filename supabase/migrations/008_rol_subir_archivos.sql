-- =====================================================================
-- Rol "uploader" = "Ver y subir archivos" (30-nov-2026)
--
-- Para que el cliente (ej.: César) vea todo y pueda subir cartolas, PDF,
-- Excel y capturas de cada empresa, sin poder cambiar nada más:
-- no edita movimientos, categorías, reglas, deudas, ahorros, el acuerdo
-- ni el acceso. Lo que sube queda cargado igual que si lo subiera Elí
-- (sin duplicados, con su archivo guardado en la bandeja).
-- =====================================================================

alter table public.memberships drop constraint if exists memberships_role_check;
alter table public.memberships add constraint memberships_role_check
  check (role in ('owner','admin','uploader','viewer'));
alter table public.org_invites drop constraint if exists org_invites_role_check;
alter table public.org_invites add constraint org_invites_role_check
  check (role in ('owner','admin','uploader','viewer'));

create or replace function private.can_upload_org(p_org uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists (
    select 1 from public.memberships m
    where m.org_id = p_org and m.user_id = (select auth.uid()) and m.role in ('owner','admin','uploader')
  );
$$;
grant execute on function private.can_upload_org(uuid) to authenticated;

-- Solo AGREGAR (insert). Las políticas de editar y borrar siguen siendo de owner/admin.
create policy transactions_insert_upload on public.transactions for insert to authenticated
  with check ((select private.can_upload_org(org_id)));
create policy imports_insert_upload on public.imports for insert to authenticated
  with check ((select private.can_upload_org(org_id)));
create policy documents_insert_upload on public.documents for insert to authenticated
  with check ((select private.can_upload_org(org_id)));
create policy accounts_insert_upload on public.accounts for insert to authenticated
  with check ((select private.can_upload_org(org_id)));
create policy documentos_write_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'documentos' and private.can_upload_org(((storage.foldername(name))[1])::uuid));

-- Después de cada carga, la app verifica los ahorros contra la cartola. La verificación es automática
-- y objetiva (nadie declara ahorros a mano), así que también puede correr tras una carga del cliente.
do $$
declare v_def text;
begin
  v_def := pg_get_functiondef('public.verify_savings(uuid)'::regprocedure);
  if position('if not private.can_edit_org(p_org) then raise exception' in v_def) = 0 then
    raise exception 'verify_savings cambió: revisar el permiso a mano';
  end if;
  execute replace(v_def, 'if not private.can_edit_org(p_org) then raise exception',
                         'if not private.can_upload_org(p_org) then raise exception');
end $$;
