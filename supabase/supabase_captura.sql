-- Captura de datos Benadi: tablas cap_* para la página de captura (móvil, sin internet + sincronización).
-- Seguridad: solo usuarios autenticados cuyo correo esté en cap_usuarios pueden leer/crear/editar.
-- No se borra nada desde la app: borrar = marcar eliminado_en (así el borrado llega a todos los celulares).

create table public.cap_usuarios (
  email text primary key check (email = lower(email)),
  nombre text,
  agregado_en timestamptz not null default now()
);
alter table public.cap_usuarios enable row level security;
revoke all on public.cap_usuarios from anon, authenticated;

create function public.cap_autorizado() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.cap_usuarios u where u.email = lower(coalesce(auth.jwt()->>'email','')))
$$;
revoke execute on function public.cap_autorizado() from public, anon;
grant execute on function public.cap_autorizado() to authenticated;

-- Sello de servidor: quién creó/editó y cuándo llegó a la base (sirve para la sincronización incremental).
create function public.cap_sello() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.usuario_id := auth.uid();
    new.usuario_email := lower(auth.jwt()->>'email');
  else
    new.usuario_id := old.usuario_id;
    new.usuario_email := old.usuario_email;
    new.creado_en := old.creado_en;
  end if;
  new.editado_por_email := lower(auth.jwt()->>'email');
  new.sincronizado_en := clock_timestamp();
  return new;
end $$;

create table public.cap_clientes (
  id uuid primary key default gen_random_uuid(),
  nombre_empresa text,
  nit text,
  correo text,
  direccion text,
  ciudad text,
  actividad_economica text,
  normas_requeridas text,
  responsable_mtto_nombre text,
  responsable_mtto_telefono text,
  responsable_mtto_correo text,
  notas text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_clientes(sincronizado_en);

alter table public.cap_clientes enable row level security;
create policy "cap_clientes leer" on public.cap_clientes for select to authenticated using (public.cap_autorizado());
create policy "cap_clientes crear" on public.cap_clientes for insert to authenticated with check (public.cap_autorizado());
create policy "cap_clientes editar" on public.cap_clientes for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_clientes_sello before insert or update on public.cap_clientes for each row execute function public.cap_sello();
revoke all on public.cap_clientes from anon;
revoke delete, truncate on public.cap_clientes from authenticated;
grant select, insert, update on public.cap_clientes to authenticated;

create table public.cap_vehiculos (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid references public.cap_clientes(id) on delete set null,
  tipo_vehiculo text,
  marca text,
  placa text,
  modelo text,
  vin_serie text,
  anio numeric,
  uso_vehiculo text,
  ref_caja_cambios text,
  tipo_bomba text,
  ref_bomba_hidraulica text,
  ref_toma_fuerza text,
  km_actual numeric,
  km_fecha_lectura date,
  horas_semana_estimadas numeric,
  horometro numeric,
  operador_nombre text,
  operador_telefono text,
  notas text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_vehiculos(sincronizado_en);
create index on public.cap_vehiculos(cliente_id);
alter table public.cap_vehiculos enable row level security;
create policy "cap_vehiculos leer" on public.cap_vehiculos for select to authenticated using (public.cap_autorizado());
create policy "cap_vehiculos crear" on public.cap_vehiculos for insert to authenticated with check (public.cap_autorizado());
create policy "cap_vehiculos editar" on public.cap_vehiculos for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_vehiculos_sello before insert or update on public.cap_vehiculos for each row execute function public.cap_sello();
revoke all on public.cap_vehiculos from anon;
revoke delete, truncate on public.cap_vehiculos from authenticated;
grant select, insert, update on public.cap_vehiculos to authenticated;

create table public.cap_instalaciones (
  id uuid primary key default gen_random_uuid(),
  vehiculo_id uuid references public.cap_vehiculos(id) on delete set null,
  fecha_instalacion date,
  lugar_instalacion text,
  instalador text,
  km_en_instalacion numeric,
  horas_semana_estimadas numeric,
  factura text,
  notas text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_instalaciones(sincronizado_en);
create index on public.cap_instalaciones(vehiculo_id);
alter table public.cap_instalaciones enable row level security;
create policy "cap_instalaciones leer" on public.cap_instalaciones for select to authenticated using (public.cap_autorizado());
create policy "cap_instalaciones crear" on public.cap_instalaciones for insert to authenticated with check (public.cap_autorizado());
create policy "cap_instalaciones editar" on public.cap_instalaciones for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_instalaciones_sello before insert or update on public.cap_instalaciones for each row execute function public.cap_sello();
revoke all on public.cap_instalaciones from anon;
revoke delete, truncate on public.cap_instalaciones from authenticated;
grant select, insert, update on public.cap_instalaciones to authenticated;

create table public.cap_componentes (
  id uuid primary key default gen_random_uuid(),
  vehiculo_id uuid references public.cap_vehiculos(id) on delete set null,
  instalacion_id uuid references public.cap_instalaciones(id) on delete set null,
  tipo_componente text,
  marca text,
  referencia text,
  serie text,
  factura text,
  garantia_hasta date,
  fluido_tipo text,
  fluido_viscosidad text,
  fluido_volumen_l numeric,
  notas text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_componentes(sincronizado_en);
create index on public.cap_componentes(vehiculo_id);
create index on public.cap_componentes(instalacion_id);
alter table public.cap_componentes enable row level security;
create policy "cap_componentes leer" on public.cap_componentes for select to authenticated using (public.cap_autorizado());
create policy "cap_componentes crear" on public.cap_componentes for insert to authenticated with check (public.cap_autorizado());
create policy "cap_componentes editar" on public.cap_componentes for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_componentes_sello before insert or update on public.cap_componentes for each row execute function public.cap_sello();
revoke all on public.cap_componentes from anon;
revoke delete, truncate on public.cap_componentes from authenticated;
grant select, insert, update on public.cap_componentes to authenticated;

create table public.cap_mantenimientos (
  id uuid primary key default gen_random_uuid(),
  vehiculo_id uuid references public.cap_vehiculos(id) on delete set null,
  fecha date,
  tipo text,
  tarea text,
  sistema_componente text,
  tecnico text,
  km_lectura numeric,
  horometro_lectura numeric,
  proximo_km numeric,
  proximo_fecha date,
  costo_cop numeric,
  factura text,
  notas text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_mantenimientos(sincronizado_en);
create index on public.cap_mantenimientos(vehiculo_id);
alter table public.cap_mantenimientos enable row level security;
create policy "cap_mantenimientos leer" on public.cap_mantenimientos for select to authenticated using (public.cap_autorizado());
create policy "cap_mantenimientos crear" on public.cap_mantenimientos for insert to authenticated with check (public.cap_autorizado());
create policy "cap_mantenimientos editar" on public.cap_mantenimientos for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_mantenimientos_sello before insert or update on public.cap_mantenimientos for each row execute function public.cap_sello();
revoke all on public.cap_mantenimientos from anon;
revoke delete, truncate on public.cap_mantenimientos from authenticated;
grant select, insert, update on public.cap_mantenimientos to authenticated;

create table public.cap_planes (
  id uuid primary key default gen_random_uuid(),
  aplica_a_tipo_vehiculo text,
  vehiculo_id uuid references public.cap_vehiculos(id) on delete set null,
  sistema_componente text,
  accion text,
  cada_km numeric,
  cada_horas numeric,
  cada_dias numeric,
  fuente text,
  observaciones text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_planes(sincronizado_en);
create index on public.cap_planes(vehiculo_id);
alter table public.cap_planes enable row level security;
create policy "cap_planes leer" on public.cap_planes for select to authenticated using (public.cap_autorizado());
create policy "cap_planes crear" on public.cap_planes for insert to authenticated with check (public.cap_autorizado());
create policy "cap_planes editar" on public.cap_planes for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_planes_sello before insert or update on public.cap_planes for each row execute function public.cap_sello();
revoke all on public.cap_planes from anon;
revoke delete, truncate on public.cap_planes from authenticated;
grant select, insert, update on public.cap_planes to authenticated;

create table public.cap_servicios (
  id uuid primary key default gen_random_uuid(),
  vehiculo_id uuid references public.cap_vehiculos(id) on delete set null,
  tipo_servicio text,
  fecha date,
  volumen_aceite_l numeric,
  gestor_disposicion text,
  certificado_numero text,
  costo_cop numeric,
  notas text,
  capturado_por text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  eliminado_en timestamptz,
  usuario_id uuid,
  usuario_email text,
  editado_por_email text,
  sincronizado_en timestamptz not null default clock_timestamp()
);
create index on public.cap_servicios(sincronizado_en);
create index on public.cap_servicios(vehiculo_id);
alter table public.cap_servicios enable row level security;
create policy "cap_servicios leer" on public.cap_servicios for select to authenticated using (public.cap_autorizado());
create policy "cap_servicios crear" on public.cap_servicios for insert to authenticated with check (public.cap_autorizado());
create policy "cap_servicios editar" on public.cap_servicios for update to authenticated using (public.cap_autorizado()) with check (public.cap_autorizado());
create trigger cap_servicios_sello before insert or update on public.cap_servicios for each row execute function public.cap_sello();
revoke all on public.cap_servicios from anon;
revoke delete, truncate on public.cap_servicios from authenticated;
grant select, insert, update on public.cap_servicios to authenticated;

-- Vistas para extraer información (respetan los permisos de quien consulta).
create view public.cap_vehiculos_vista with (security_invoker = true) as
select v.*, c.nombre_empresa as cliente_nombre, c.nit as cliente_nit
from public.cap_vehiculos v left join public.cap_clientes c on c.id = v.cliente_id
where v.eliminado_en is null;

create view public.cap_mantenimientos_vista with (security_invoker = true) as
select m.*, v.placa, v.tipo_vehiculo, v.marca as vehiculo_marca, c.nombre_empresa as cliente_nombre
from public.cap_mantenimientos m
left join public.cap_vehiculos v on v.id = m.vehiculo_id
left join public.cap_clientes c on c.id = v.cliente_id
where m.eliminado_en is null;

create view public.cap_componentes_vista with (security_invoker = true) as
select k.*, v.placa, c.nombre_empresa as cliente_nombre
from public.cap_componentes k
left join public.cap_vehiculos v on v.id = k.vehiculo_id
left join public.cap_clientes c on c.id = v.cliente_id
where k.eliminado_en is null;

revoke all on public.cap_vehiculos_vista, public.cap_mantenimientos_vista, public.cap_componentes_vista from anon;
grant select on public.cap_vehiculos_vista, public.cap_mantenimientos_vista, public.cap_componentes_vista to authenticated;
