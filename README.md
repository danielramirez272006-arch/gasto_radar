# GastoRadar

Sistema web de **control de gastos personales** construido 100 % con **Elixir y Phoenix LiveView**, como parte del ejercicio *"Sistema pequeño con IA en un stack desconocido, de cero a producción"*.

> **URL pública en producción:** *(pendiente de despliegue)*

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

El proyecto está preparado para desplegarse como contenedor Docker / Phoenix Release (por ejemplo en **Render** o **Fly.io** con PostgreSQL administrado). *(Se actualizará esta sección con los pasos finales y la URL pública al completar la fase de despliegue).*

---

## Documentación del ejercicio

- [Ficha de investigación del stack](docs/ficha-investigacion.md)
- [Bitácora de prompts](docs/bitacora-prompts.md)
- [Reflexión escrita](docs/reflexion.md)
