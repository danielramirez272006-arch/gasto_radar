# GastoRadar

Sistema web de **control de gastos personales** construido 100 % con **Elixir y Phoenix LiveView**, como parte del ejercicio *"Sistema pequeño con IA en un stack desconocido, de cero a producción"*.

> **URL pública en producción:** [https://gasto-radar.onrender.com](https://gasto-radar.onrender.com)

---

## Descripción del sistema

**GastoRadar** permite registrar, consultar, filtrar, editar y eliminar gastos personales en una sola pantalla reactiva en tiempo real, con persistencia en PostgreSQL:

- **CRUD completo de gastos:** descripción, monto, fecha y categoría (`Alimentación`, `Transporte`, `Vivienda`, `Servicios`, `Salud`, `Entretenimiento`, `Otros`).
- **Resumen mensual (funcionalidad extra):** tarjetas KPI (*Total del mes*, *Movimientos*, *Promedio*, *Mayor categoría*), filtro por mes (`YYYY-MM`) y categoría, gráfica donut SVG animada y desglose porcentual por categoría.
- **Tema claro y oscuro:** paleta neutra (*Obsidian / Zinc + Blue*) con soporte de cambio de tema en la barra superior.

---

## Stack tecnológico

| Capa | Tecnología |
| :--- | :--- |
| **Lenguaje** | Elixir `1.20.5` (Erlang/OTP `29`) |
| **Framework web** | Phoenix `1.8.17` + Phoenix LiveView `1.2` |
| **Base de datos y ORM** | PostgreSQL + Ecto (`ecto_sql`, `postgrex`) |
| **Estilos e íconos** | Tailwind CSS `v4` + DaisyUI `v5` + Heroicons |
| **Servidor HTTP** | Bandit |

---

## Estructura del proyecto

```text
gasto_radar/
├── assets/                 # CSS (Tailwind v4 + DaisyUI) y JS base de Phoenix
├── config/                 # Configuración por entorno (dev, test, prod, runtime)
├── docs/                   # Entregables documentales del ejercicio
│   ├── ficha-investigacion.md
│   ├── bitacora-prompts.md
│   └── reflexion.md
├── lib/
│   ├── gasto_radar/        # Repo Ecto, esquema Gasto y contexto Gastos
│   └── gasto_radar_web/    # Router, Layouts y LiveView (GastoLive.Index)
├── priv/repo/migrations/   # Migración de la tabla gastos
└── test/                   # Pruebas unitarias y de LiveView
```

---

## Cómo ejecutarlo en local (Windows / PowerShell)

### Requisitos previos
- **Erlang/OTP** y **Elixir** instalados y agregados al `PATH`
- **PostgreSQL** corriendo en `localhost:5432` (por defecto `config/dev.exs` usa usuario `postgres` y contraseña `postgres` para desarrollo local)

### Pasos

```powershell
# 1. Clonar el repositorio
git clone https://github.com/danielramirez272006-arch/gasto_radar.git
cd gasto_radar

# 2. Instalar dependencias, crear base de datos, migrar y compilar assets
mix setup

# 3. Iniciar el servidor Phoenix
mix phx.server
```

Luego abre **`http://127.0.0.1:4000/`** en tu navegador.

### Pruebas automatizadas

```powershell
mix test
# o verificación completa (compilación estricta, formato y pruebas)
mix precommit
```

---

## Seguridad y variables de entorno

No se almacenan contraseñas ni llaves de producción en el repositorio. Para entornos de producción (`config/runtime.exs`) se utilizan variables de entorno:

- `DATABASE_URL`: cadena de conexión a PostgreSQL.
- `SECRET_KEY_BASE`: llave secreta generada con `mix phx.gen.secret`.
- `PHX_HOST`: dominio público de la aplicación.
- `PORT`: puerto HTTP del servidor (por defecto `4000`).

---

## Despliegue en producción

La aplicación está desplegada en **Render** (Web Service Free con Docker) conectada a una base de datos **PostgreSQL** administrada en **Neon** (Free tier):

1. Se generó el release y contenedor con `mix phx.gen.release --docker`.
2. El `Dockerfile` compila los assets (`mix assets.deploy`), genera el release en `MIX_ENV=prod` y al iniciar el contenedor ejecuta automáticamente `/app/bin/migrate && /app/bin/server`.
3. En Render se configuraron las variables de entorno `DATABASE_URL`, `ECTO_SSL=true`, `SECRET_KEY_BASE` y `POOL_SIZE=5`.
4. URL pública activa: **[https://gasto-radar.onrender.com](https://gasto-radar.onrender.com)** *(en plan gratuito el contenedor puede tardar unos segundos en despertar tras inactividad)*.

---

## Documentación del ejercicio

- [Ficha de investigación del stack](docs/ficha-investigacion.md)
- [Bitácora de prompts](docs/bitacora-prompts.md)
- [Reflexión escrita](docs/reflexion.md)
