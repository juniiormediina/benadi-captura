# Captura de datos · Benadi Company

Página para capturar desde el celular clientes, vehículos, instalaciones, componentes, mantenimientos, planes y servicios. Guarda sin internet y sincroniza con Supabase (proyecto `benadi-captura`).

- `index.html`: la página completa (un solo archivo).
- `supabase/supabase_captura.sql`: tablas `cap_*`, vistas y seguridad (RLS). Solo los correos en `cap_usuarios` pueden leer y escribir.

Para dar acceso a alguien: crear el usuario en Supabase › Authentication › Users (correo + contraseña, Auto Confirm) y agregarlo:

```sql
insert into public.cap_usuarios(email, nombre) values ('correo@ejemplo.com', 'Nombre');
```
