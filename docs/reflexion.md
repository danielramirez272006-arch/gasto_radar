# Reflexión escrita — GastoRadar (Elixir + Phoenix)

**Proyecto:** GastoRadar  
**Stack:** Elixir `1.20.5`, Phoenix `1.8.17` (LiveView), PostgreSQL + Ecto, Tailwind CSS v4  

---

### 1. ¿Qué tan rápido lograste entender un lenguaje nuevo con ayuda de la IA? ¿Qué te costó más?
Con ayuda de la IA fue bastante rápido entender la estructura general de un proyecto Phoenix porque hace una analogía clara entre conceptos conocidos (modelos, rutas, vistas) y su equivalente en Elixir (**esquemas Ecto**, **contextos**, **router** y **LiveView**). En una sola sesión pude leer cómo fluye un evento desde el navegador (`phx-submit="save"`) hasta `handle_event/3` en `GastoLive.Index`, de ahí al contexto `Gastos.create_gasto/1` y finalmente a PostgreSQL.

Lo que más me costó al inicio no fue la sintaxis de Elixir, sino el **ecosistema y la configuración del entorno**: entender qué hace `mix` vs `hex` vs `rebar`, por qué el `PATH` en Windows no se actualizó automáticamente en la terminal integrada tras instalar Erlang/Elixir, y cómo funciona el flujo de assets (`esbuild` + `tailwind` v4) junto con LiveView sin JavaScript manual.

---

### 2. Describe un error que la IA cometió y cómo lo detectaste
Durante la construcción ocurrieron dos fallos concretos que detectamos al probar y revisar el resultado:
1. **Advertencia en formularios LiveView:** Al ejecutar la suite de pruebas (`mix precommit`), Phoenix LiveView lanzó varios warnings indicando: `Detected a form with phx-change but missing id`. Al revisar la salida del comando, la IA identificó que el `<form phx-change="filter">` en `index.ex` no tenía atributo `id` para recuperación ante desconexiones, y lo corrigió agregando `id="filter-form"`.
2. **Estética "genérica de IA" en el primer diseño:** La primera versión del modo oscuro usaba los tonos índigo/violeta por defecto y efectos de brillo difuminado que hacían que la interfaz se viera artificial. Al revisarla visualmente en Chrome, le pedí explícitamente cambiar a una paleta sobria (*Obsidian / Zinc + Blue* con bordes finos de `1px`).

---

### 3. ¿Qué parte fue más difícil: construir o desplegar? ¿Por qué?
**Desplegar** fue claramente la parte más retadora. En local, una vez instalado Elixir y con PostgreSQL corriendo, construir las migraciones, el CRUD y la interfaz LiveView fue muy fluido y las 11 pruebas pasaron en menos de un segundo.

En cambio, al pasar a producción aparecieron detalles propios de la infraestructura real:
- Configurar `mix phx.gen.release --docker` y ajustar el `Dockerfile` para que ejecute `/app/bin/migrate` antes de iniciar el servidor.
- Manejar variables de entorno en `config/runtime.exs` (`DATABASE_URL`, `SECRET_KEY_BASE`, `RENDER_EXTERNAL_HOSTNAME` y `ECTO_SSL=true`).
- Adaptarse a las restricciones reales de los planes gratuitos: Render no permitió crear una segunda base de datos PostgreSQL gratuita en el mismo workspace, lo que obligó a combinar **Render (Web Service Docker)** con **Neon (PostgreSQL Free)** y habilitar SSL.

---

### 4. ¿Confías en el código que entregaste? ¿Qué revisarías antes de usarlo con usuarios reales?
Confío en el código para el alcance de este ejercicio porque cumple el CRUD completo, valida datos con `Ecto.Changeset` (monto mayor a 0, campos obligatorios, lista cerrada de categorías), maneja estados vacíos y cuenta con **11 pruebas automatizadas** (unitarias y de LiveView) que pasan sin advertencias.

Sin embargo, antes de abrirlo a usuarios reales revisaría y agregaría:
- **Autenticación y autorización:** actualmente todos los gastos son globales en la misma tabla; habría que añadir cuentas de usuario (`mix phx.gen.auth`) y asociar `user_id` a cada gasto.
- **Paginación y límites:** si un usuario registra miles de gastos, cargar todos en memoria en una tabla sin paginar degradaría el rendimiento (conviene usar LiveView `stream` y paginación).
- **Seguridad y observabilidad en producción:** configurar `force_ssl` estricto, respaldos automáticos de la base de datos y monitoreo de errores.

---

### 5. ¿Qué habilidades necesita un desarrollador cuando la IA escribe el código?
Aunque la IA escriba el 100 % de la sintaxis, el desarrollador sigue siendo el responsable técnico del sistema y necesita principalmente:
- **Criterio de arquitectura y alcance:** saber cuándo simplificar (por ejemplo, cambiar de dos apps React + API a un único proyecto Phoenix LiveView).
- **Capacidad de verificación y debugging:** leer mensajes de error, correr pruebas, revisar la consola del navegador y devolver contexto exacto a la IA.
- **Formulación clara de requisitos (prompting):** pedir cambios pequeños, verificables y con restricciones claras (sin secretos en el repo, 100 % gratuito, diseño sobrio).
- **Lectura crítica de código:** entender qué hace cada capa (esquema, contexto, migración, vista) para no depender ciegamente de lo que genera el modelo.
