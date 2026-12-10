# Acceso (cuenta de usuario) desde la ficha de Personal — web

Fecha: 09/12/2026

## Problema

- La sección "Acceso" de la ficha guardaba usuario y dos contraseñas en `tpersonal`
  (`usuario`, `pwd`, `pwd_web`) en texto plano. Nunca se usaban para iniciar sesión.
- La cuenta real (auth.users + `usuarios`) solo se gestionaba desde la pantalla Usuarios.
- Al editar una ficha, el diálogo no reenviaba `usuario_id` → se borraba el enlace ficha ↔ cuenta.

## Solución

Al guardar la ficha (crear o editar), `PersonalBloc` llama a `AccesoPersonalService`:

1. Busca la cuenta enlazada: `tpersonal.usuario_id` o, si no, `usuarios.personal_id = ficha`.
2. **Con cuenta** → `admin-users/update` (nombre, apellidos, DNI; conserva rol, empresa y estado)
   y, si se escribió una clave, `admin-users/reset_password`.
3. **Sin cuenta y con clave** → `admin-users/create` con el email de la ficha, el rol elegido
   y `personal_id`. Si el email o el DNI ya existen, el servidor lo rechaza (nunca se toca otra cuenta).
4. Enlaza `tpersonal.usuario_id`.
5. En alta: si falla el acceso, se borra la ficha recién creada (rollback) y se muestra el error.

Formulario:
- Usuario = DNI (solo lectura).
- Una sola clave (web y móvil usan la misma cuenta), vacía = no cambiar. Mín. 6 caracteres.
- Rol (solo si aún no tiene cuenta): administrativo, conductor (defecto), operador, sanitario, técnico.
- La clave puesta por un gestor queda como provisional (comportamiento actual de `admin-users`).
- `pwd`/`pwd_web` se guardan a null → cada ficha guardada limpia su clave en claro.

## Estado

- ✅ 09/12: claves en claro vaciadas (migración `tpersonal_vaciar_claves_en_claro`); columnas marcadas OBSOLETA.
- ✅ 09/12: `pwd`/`pwdWeb` quitados de `PersonalEntity` (la web nueva ya no los envía).
- ⏳ Tras publicar la web nueva: `alter table public.tpersonal drop column pwd, drop column pwd_web;`
  (antes no: la web publicada aún los envía al guardar y fallaría).
