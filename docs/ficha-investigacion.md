# Ficha de investigación del stack: Elixir + Phoenix + PostgreSQL

**Proyecto:** GastoRadar (Control de gastos personales)  
**Fecha:** 26 de noviembre de 2026  

---

## 1. ¿Qué es el lenguaje (Elixir)?
**Elixir** es un lenguaje de programación funcional, concurrente y tolerante a fallos creado en 2011 sobre la máquina virtual de Erlang (**BEAM**).  
Sus características principales son:
- **Inmutabilidad:** los datos no se modifican en memoria; cada transformación produce un nuevo valor, reduciendo errores por estado compartido.
- **Concurrencia ligera:** usa procesos aislados gestionados por la BEAM (no hilos del sistema operativo), permitiendo miles de conexiones simultáneas con bajo consumo de RAM.
- **Operador pipe (`|>`):** encadena funciones de izquierda a derecha, haciendo el código muy legible (`gasto |> Gasto.changeset(attrs) |> Repo.insert()`).

## 2. ¿Cómo se instala en Windows?
1. Instalar **Erlang/OTP** (requisito base de la VM BEAM) y **Elixir** mediante `winget`:
   ```powershell
   winget install --id Erlang.ErlangOTP -e
   winget install --id Elixir.Elixir -e
   ```
2. Verificar en PowerShell con `erl` y `elixir --version` (asegurando que `C:\Program Files\Erlang OTP\bin` y `C:\Program Files\Elixir\bin` estén en el `PATH`).
3. Instalar el gestor de paquetes **Hex**, **Rebar** y el generador de proyectos **Phoenix**:
   ```powershell
   mix local.hex --force
   mix local.rebar --force
   mix archive.install hex phx_new --force
   ```

## 3. ¿Qué framework web se usa (Phoenix + LiveView)?
**Phoenix** es el framework web principal de Elixir (arquitectura MVC / Contextos). Para **GastoRadar** se utilizó **Phoenix LiveView**, que permite construir interfaces web interactivas en tiempo real directamente en Elixir sin escribir JavaScript de cliente:
- El servidor mantiene una conexión **WebSocket** ligera con el navegador.
- Eventos como `phx-submit`, `phx-change` y `phx-click` actualizan el estado en el servidor y envían únicamente los cambios mínimos del DOM al navegador.
- Para persistencia se usa **Ecto** (`Repo`, `Schema`, `Changeset` y migraciones SQL) conectado a **PostgreSQL**, y para estilos **Tailwind CSS v4** con **DaisyUI v5** y **Heroicons** integrados en el pipeline de assets (`esbuild` + `tailwind`).

## 4. Estructura de un proyecto Phoenix
- `config/`: archivos de configuración por entorno (`config.exs`, `dev.exs`, `test.exs`, `prod.exs`, `runtime.exs`).
- `lib/gasto_radar/`: lógica de negocio, contexto `Gastos`, esquema `Gasto`, `Repo` y `Release`.
- `lib/gasto_radar_web/`: capa web (`router.ex`, `endpoint.ex`, `layouts.ex` y `live/gasto_live/index.ex`).
- `priv/repo/migrations/`: migraciones SQL versionadas (`create_gastos`).
- `test/`: pruebas unitarias (`DataCase`) y de interfaz en vivo (`ConnCase` + `Phoenix.LiveViewTest`).

## 5. Opciones de despliegue gratuito investigadas
| Plataforma | Soporte Elixir/Phoenix | Base de datos | Requisitos / Notas |
| :--- | :--- | :--- | :--- |
| **Render** | Docker (`Dockerfile` generado con `mix phx.gen.release --docker`) | PostgreSQL Free (1 por cuenta) o externo (Neon) | **Sin tarjeta de crédito** en plan Free; duerme tras inactividad. |
| **Neon** | — (solo base de datos) | PostgreSQL serverless gratuita | **Sin tarjeta de crédito**; ideal para conectar con Render vía `DATABASE_URL` + SSL. |
| **Fly.io** | Soporte nativo (`fly launch`) | Postgres / Managed | Suele requerir tarjeta incluso en plan gratuito. |
| **Gigalixir** | PaaS especializado en Elixir/Phoenix | Tier gratuito limitado | Soporta releases nativos sin Docker. |

**Elección final para GastoRadar:** **Render (Web Service Docker Free)** + **Neon (PostgreSQL Free)**, ambos sin tarjeta de crédito y configurados mediante variables de entorno (`DATABASE_URL`, `ECTO_SSL`, `SECRET_KEY_BASE`, `POOL_SIZE`).
