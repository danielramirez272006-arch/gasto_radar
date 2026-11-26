defmodule GastoRadarWeb.GastoLive.Index do
  use GastoRadarWeb, :live_view

  alias GastoRadar.Gastos
  alias GastoRadar.Gastos.Gasto

  @donut_circumference 251.33

  @impl true
  def mount(_params, _session, socket) do
    current_month = Calendar.strftime(Date.utc_today(), "%Y-%m")

    socket =
      socket
      |> assign(:mes, current_month)
      |> assign(:categoria_filtro, "")
      |> assign(:editing_gasto, nil)
      |> assign(:last_created_id, nil)
      |> assign(:form, to_form(Gastos.change_gasto(%Gasto{fecha: Date.utc_today()})))
      |> load_data()

    {:ok, socket}
  end

  @impl true
  def handle_event("filter", %{"mes" => mes, "categoria" => categoria}, socket) do
    socket =
      socket
      |> assign(:mes, mes)
      |> assign(:categoria_filtro, categoria)
      |> assign(:last_created_id, nil)
      |> load_data()

    {:noreply, socket}
  end

  @impl true
  def handle_event("validate", %{"gasto" => gasto_params}, socket) do
    target = socket.assigns.editing_gasto || %Gasto{}
    changeset = Gastos.change_gasto(target, gasto_params) |> Map.put(:action, :validate)
    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  @impl true
  def handle_event("save", %{"gasto" => gasto_params}, socket) do
    case socket.assigns.editing_gasto do
      nil ->
        case Gastos.create_gasto(gasto_params) do
          {:ok, gasto} ->
            {:noreply,
             socket
             |> put_flash(:info, "Gasto registrado correctamente.")
             |> assign(:last_created_id, gasto.id)
             |> reset_form()
             |> load_data()}

          {:error, changeset} ->
            {:noreply, assign(socket, :form, to_form(changeset))}
        end

      gasto ->
        case Gastos.update_gasto(gasto, gasto_params) do
          {:ok, updated} ->
            {:noreply,
             socket
             |> put_flash(:info, "Gasto actualizado correctamente.")
             |> assign(:last_created_id, updated.id)
             |> reset_form()
             |> load_data()}

          {:error, changeset} ->
            {:noreply, assign(socket, :form, to_form(changeset))}
        end
    end
  end

  @impl true
  def handle_event("edit", %{"id" => id}, socket) do
    gasto = Gastos.get_gasto!(id)
    changeset = Gastos.change_gasto(gasto)

    {:noreply,
     socket
     |> assign(:editing_gasto, gasto)
     |> assign(:last_created_id, nil)
     |> assign(:form, to_form(changeset))}
  end

  @impl true
  def handle_event("cancel_edit", _params, socket) do
    {:noreply, reset_form(socket)}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    gasto = Gastos.get_gasto!(id)
    {:ok, _} = Gastos.delete_gasto(gasto)

    socket =
      if socket.assigns.editing_gasto && socket.assigns.editing_gasto.id == gasto.id do
        reset_form(socket)
      else
        socket
      end

    {:noreply,
     socket
     |> put_flash(:info, "Gasto eliminado.")
     |> assign(:last_created_id, nil)
     |> load_data()}
  end

  defp load_data(socket) do
    mes = socket.assigns.mes
    categoria = socket.assigns.categoria_filtro

    gastos = Gastos.list_gastos(mes: mes, categoria: categoria)
    resumen = Gastos.resumen_mensual(mes)

    socket
    |> assign(:gastos, gastos)
    |> assign(:resumen, resumen)
    |> assign(:donut_segments, build_donut_segments(resumen.por_categoria))
  end

  defp reset_form(socket) do
    socket
    |> assign(:editing_gasto, nil)
    |> assign(:form, to_form(Gastos.change_gasto(%Gasto{fecha: Date.utc_today()})))
  end

  defp build_donut_segments(por_categoria) do
    {segments, _acc} =
      Enum.map_reduce(por_categoria, 0.0, fn item, prev_pct ->
        pct = item.porcentaje / 100.0
        dash = Float.round(pct * @donut_circumference, 2)
        offset = Float.round(-prev_pct * @donut_circumference, 2)

        segment = %{
          categoria: item.categoria,
          porcentaje: item.porcentaje,
          dash: dash,
          offset: offset,
          color: categoria_stroke_color(item.categoria)
        }

        {segment, prev_pct + pct}
      end)

    segments
  end

  defp format_money(decimal) do
    "$#{Decimal.round(decimal, 2) |> Decimal.to_string()}"
  end

  defp promedio_gasto(%{count: 0}), do: Decimal.new("0.00")

  defp promedio_gasto(%{total: total, count: count}) do
    Decimal.div(total, Decimal.new(count))
  end

  defp categoria_icon("Alimentación"), do: "hero-shopping-bag"
  defp categoria_icon("Transporte"), do: "hero-truck"
  defp categoria_icon("Vivienda"), do: "hero-home"
  defp categoria_icon("Servicios"), do: "hero-bolt"
  defp categoria_icon("Salud"), do: "hero-heart"
  defp categoria_icon("Entretenimiento"), do: "hero-film"
  defp categoria_icon(_), do: "hero-tag"

  defp categoria_stroke_color("Alimentación"), do: "#10b981"
  defp categoria_stroke_color("Transporte"), do: "#0ea5e9"
  defp categoria_stroke_color("Vivienda"), do: "#8b5cf6"
  defp categoria_stroke_color("Servicios"), do: "#f59e0b"
  defp categoria_stroke_color("Salud"), do: "#f43f5e"
  defp categoria_stroke_color("Entretenimiento"), do: "#d946ef"
  defp categoria_stroke_color(_), do: "#64748b"

  defp categoria_badge_class("Alimentación"),
    do: "bg-emerald-500/12 text-emerald-700 dark:text-emerald-300 border-emerald-500/20"

  defp categoria_badge_class("Transporte"),
    do: "bg-sky-500/12 text-sky-700 dark:text-sky-300 border-sky-500/20"

  defp categoria_badge_class("Vivienda"),
    do: "bg-violet-500/12 text-violet-700 dark:text-violet-300 border-violet-500/20"

  defp categoria_badge_class("Servicios"),
    do: "bg-amber-500/12 text-amber-700 dark:text-amber-300 border-amber-500/20"

  defp categoria_badge_class("Salud"),
    do: "bg-rose-500/12 text-rose-700 dark:text-rose-300 border-rose-500/20"

  defp categoria_badge_class("Entretenimiento"),
    do: "bg-fuchsia-500/12 text-fuchsia-700 dark:text-fuchsia-300 border-fuchsia-500/20"

  defp categoria_badge_class(_),
    do: "bg-slate-500/12 text-slate-700 dark:text-slate-300 border-slate-500/20"

  defp categoria_bar_class("Alimentación"), do: "bg-emerald-500"
  defp categoria_bar_class("Transporte"), do: "bg-sky-500"
  defp categoria_bar_class("Vivienda"), do: "bg-violet-500"
  defp categoria_bar_class("Servicios"), do: "bg-amber-500"
  defp categoria_bar_class("Salud"), do: "bg-rose-500"
  defp categoria_bar_class("Entretenimiento"), do: "bg-fuchsia-500"
  defp categoria_bar_class(_), do: "bg-slate-500"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div id="top" class="relative space-y-5">
        <%!-- Textura arquitectónica sutil en la zona superior (Land-book / Antimetal) --%>
        <div class="bg-subtle-grid pointer-events-none absolute -inset-x-6 -top-7 h-56 -z-0"></div>

        <%!-- Encabezado y filtros --%>
        <div class="relative z-10 flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between motion-safe:animate-fade-up">
          <div>
            <div class="mb-2 inline-flex items-center gap-2 rounded-full border border-base-content/10 bg-base-100/80 px-3 py-1 text-[11px] font-medium text-base-content/70 backdrop-blur-sm card-highlight">
              <span class="h-1.5 w-1.5 rounded-full bg-primary"></span>
              <span>Panel mensual · {@mes}</span>
            </div>
            <h1 class="text-2xl sm:text-3xl font-semibold tracking-tight">
              Control de gastos personales
            </h1>
            <p class="mt-1 text-sm text-base-content/60">
              Registra tus gastos diarios, filtra por categoría y visualiza tu resumen mensual.
            </p>
          </div>

          <form
            id="filter-form"
            phx-change="filter"
            class="flex flex-wrap items-center gap-3 rounded-2xl border border-base-content/10 bg-base-100 p-3 card-highlight"
          >
            <div class="uiverse-field">
              <label
                for="filter-mes"
                class="block text-[11px] font-semibold uppercase tracking-wider opacity-60 mb-1"
              >
                Mes
              </label>
              <input
                id="filter-mes"
                type="month"
                name="mes"
                value={@mes}
                class="input input-bordered input-sm rounded-xl tabular-nums"
              />
            </div>
            <div class="uiverse-field">
              <label
                for="filter-categoria"
                class="block text-[11px] font-semibold uppercase tracking-wider opacity-60 mb-1"
              >
                Categoría
              </label>
              <select
                id="filter-categoria"
                name="categoria"
                class="select select-bordered select-sm rounded-xl"
              >
                <option value="" selected={@categoria_filtro == ""}>Todas</option>
                <%= for cat <- Gastos.categorias() do %>
                  <option value={cat} selected={@categoria_filtro == cat}>{cat}</option>
                <% end %>
              </select>
            </div>
          </form>
        </div>

        <%!-- Row 1: Bento KPI Grid --%>
        <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <%!-- Hero Card con borde sutil en hover (Uiverse MIT adaptado a Obsidian + Blue) --%>
          <div class="group relative rounded-2xl p-[1px] transition-all duration-300 ease-out hover:-translate-y-0.5 motion-safe:animate-fade-up">
            <div class="absolute inset-0 rounded-2xl bg-gradient-to-r from-blue-500/40 via-sky-400/25 to-base-content/15 opacity-60 transition-opacity duration-300 group-hover:opacity-100">
            </div>
            <div class="relative h-full rounded-[15px] bg-base-100 p-5 shadow-xs">
              <div class="flex items-center justify-between">
                <span class="text-xs font-medium uppercase tracking-wider text-base-content/60">
                  Total del mes
                </span>
                <span class="inline-flex items-center gap-1.5 rounded-full border border-base-content/10 bg-base-200 px-2.5 py-0.5 text-[11px] font-medium text-base-content/80">
                  <span class="inline-grid *:[grid-area:1/1]">
                    <span class="status status-primary animate-ping"></span>
                    <span class="status status-primary"></span>
                  </span>
                  En vivo
                </span>
              </div>
              <p class="mt-3 text-3xl font-bold tracking-tight tabular-nums text-primary">
                {format_money(@resumen.total)}
              </p>
              <p class="mt-1 text-xs text-base-content/50 tabular-nums">Periodo {@mes}</p>
            </div>
          </div>

          <div
            class="rounded-2xl border border-base-content/10 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:border-base-content/20 hover:shadow-sm motion-safe:animate-fade-up"
            style="animation-delay: 60ms;"
          >
            <div class="flex items-center justify-between">
              <span class="text-xs font-medium uppercase tracking-wider text-base-content/60">
                Movimientos
              </span>
              <span class="rounded-xl bg-base-200 p-2 text-base-content/70 border border-base-content/8">
                <.icon name="hero-receipt-percent" class="h-4 w-4" />
              </span>
            </div>
            <p class="mt-3 text-3xl font-bold tracking-tight tabular-nums">
              {@resumen.count}
            </p>
            <p class="mt-1 text-xs text-base-content/50">Gastos registrados</p>
          </div>

          <div
            class="rounded-2xl border border-base-content/10 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:border-base-content/20 hover:shadow-sm motion-safe:animate-fade-up"
            style="animation-delay: 120ms;"
          >
            <div class="flex items-center justify-between">
              <span class="text-xs font-medium uppercase tracking-wider text-base-content/60">
                Promedio
              </span>
              <span class="rounded-xl bg-base-200 p-2 text-base-content/70 border border-base-content/8">
                <.icon name="hero-calculator" class="h-4 w-4" />
              </span>
            </div>
            <p class="mt-3 text-3xl font-bold tracking-tight tabular-nums">
              {format_money(promedio_gasto(@resumen))}
            </p>
            <p class="mt-1 text-xs text-base-content/50">Por cada registro</p>
          </div>

          <div
            class="rounded-2xl border border-base-content/10 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:border-base-content/20 hover:shadow-sm motion-safe:animate-fade-up"
            style="animation-delay: 180ms;"
          >
            <div class="flex items-center justify-between">
              <span class="text-xs font-medium uppercase tracking-wider text-base-content/60">
                Mayor categoría
              </span>
              <span class="rounded-xl bg-base-200 p-2 text-base-content/70 border border-base-content/8">
                <.icon name="hero-trophy" class="h-4 w-4" />
              </span>
            </div>
            <p class="mt-3 text-lg font-bold tracking-tight truncate">
              {case List.first(@resumen.por_categoria) do
                nil -> "—"
                top -> top.categoria
              end}
            </p>
            <p class="mt-1 text-xs text-base-content/50 tabular-nums">
              {case List.first(@resumen.por_categoria) do
                nil -> "Sin gastos en el mes"
                top -> "#{format_money(top.total)} (#{top.porcentaje}%)"
              end}
            </p>
          </div>
        </div>

        <%!-- Row 2: Grid asimétrico (Formulario Quick-Add + Gráfica Donut SVG & Desglose) --%>
        <div class="grid grid-cols-1 gap-6 lg:grid-cols-12">
          <%!-- Formulario Crear / Editar con píldoras de categoría --%>
          <div class="lg:col-span-5 rounded-2xl border border-base-content/10 bg-base-100 p-5 sm:p-6 card-highlight motion-safe:animate-fade-up">
            <div class="flex items-center justify-between mb-4">
              <div class="flex items-center gap-2">
                <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-primary/12 text-primary">
                  <.icon
                    name={if @editing_gasto, do: "hero-pencil-square", else: "hero-plus-circle"}
                    class="h-4 w-4"
                  />
                </span>
                <h2 class="text-lg font-semibold">
                  {if @editing_gasto, do: "Editar gasto", else: "Nuevo gasto"}
                </h2>
              </div>
              <%= if @editing_gasto do %>
                <button
                  type="button"
                  phx-click="cancel_edit"
                  class="btn btn-ghost btn-xs rounded-lg active:scale-95 transition-transform"
                >
                  Cancelar
                </button>
              <% end %>
            </div>

            <.form
              for={@form}
              id="gasto-form"
              phx-change="validate"
              phx-submit="save"
              class="grid grid-cols-1 gap-3 sm:grid-cols-2"
            >
              <div class="sm:col-span-2">
                <.input
                  field={@form[:descripcion]}
                  type="text"
                  label="Descripción"
                  placeholder="Ej. Supermercado, Transporte, Café..."
                />
              </div>

              <.input
                field={@form[:monto]}
                type="number"
                step="0.01"
                min="0.01"
                label="Monto ($)"
                placeholder="0.00"
              />

              <.input
                field={@form[:fecha]}
                type="date"
                label="Fecha"
              />

              <div class="sm:col-span-2 space-y-1.5">
                <span class="block text-sm font-medium">Categoría</span>
                <div class="flex flex-wrap gap-2" role="radiogroup" aria-label="Categoría">
                  <%= for cat <- Gastos.categorias() do %>
                    <label class="cursor-pointer select-none">
                      <input
                        type="radio"
                        name={@form[:categoria].name}
                        value={cat}
                        checked={@form[:categoria].value == cat}
                        class="peer sr-only"
                      />
                      <span class="inline-flex items-center gap-1.5 rounded-full border border-base-content/15 bg-base-100 px-3 py-1.5 text-xs font-medium text-base-content/80 transition-all duration-150 hover:border-primary/40 hover:bg-primary/5 active:scale-95 peer-checked:border-primary peer-checked:bg-primary peer-checked:text-primary-content peer-checked:shadow-sm">
                        <.icon name={categoria_icon(cat)} class="h-3.5 w-3.5" />
                        {cat}
                      </span>
                    </label>
                  <% end %>
                </div>
                <%= for msg <- Enum.map(@form[:categoria].errors, &translate_error/1) do %>
                  <p class="text-xs text-error mt-1">{msg}</p>
                <% end %>
              </div>

              <div class="sm:col-span-2 pt-2">
                <button
                  type="submit"
                  phx-disable-with="Guardando..."
                  class="btn btn-primary btn-uiverse-shine group w-full rounded-xl transition-all duration-200 hover:-translate-y-0.5 hover:shadow-md active:translate-y-0 active:scale-[0.98]"
                >
                  <.icon
                    name={if @editing_gasto, do: "hero-check", else: "hero-plus"}
                    class="h-4 w-4 transition-transform duration-200 group-hover:translate-x-0.5"
                  />
                  {if @editing_gasto, do: "Guardar cambios", else: "Agregar gasto"}
                </button>
              </div>
            </.form>
          </div>

          <%!-- Gráfica Donut SVG animada + Desglose por categoría --%>
          <div class="lg:col-span-7 rounded-2xl border border-base-content/10 bg-base-100 p-5 sm:p-6 card-highlight motion-safe:animate-fade-up">
            <div class="flex items-center justify-between mb-5">
              <div>
                <h2 class="text-lg font-semibold">Desglose por categoría</h2>
                <p class="text-xs opacity-60">Distribución porcentual del mes {@mes}</p>
              </div>
              <span class="badge badge-ghost badge-sm tabular-nums">
                {length(@resumen.por_categoria)} categorías
              </span>
            </div>

            <%= if @resumen.por_categoria == [] do %>
              <div class="flex flex-col items-center justify-center rounded-2xl border border-dashed border-base-content/20 bg-base-200/40 p-10 text-center">
                <div class="mb-3 flex h-12 w-12 items-center justify-center rounded-2xl bg-primary/10 text-primary">
                  <.icon name="hero-chart-pie" class="h-6 w-6" />
                </div>
                <p class="text-sm font-semibold">Sin gastos en {@mes}</p>
                <p class="text-xs opacity-65 mt-1 max-w-xs">
                  Agrega tu primer gasto para visualizar la gráfica donut y el desglose animado por categoría.
                </p>
              </div>
            <% else %>
              <div class="grid grid-cols-1 gap-6 sm:grid-cols-12 sm:items-center">
                <%!-- Donut SVG puro animado --%>
                <div class="sm:col-span-5 flex items-center justify-center">
                  <div class="relative flex items-center justify-center">
                    <svg viewBox="0 0 100 100" class="h-44 w-44 -rotate-90 drop-shadow-sm">
                      <circle
                        cx="50"
                        cy="50"
                        r="40"
                        fill="none"
                        stroke="currentColor"
                        stroke-width="11"
                        class="text-base-content/10"
                      />
                      <%= for {seg, idx} <- Enum.with_index(@donut_segments) do %>
                        <circle
                          cx="50"
                          cy="50"
                          r="40"
                          fill="none"
                          stroke={seg.color}
                          stroke-width="11"
                          stroke-linecap="round"
                          stroke-dasharray={"#{seg.dash} 251.33"}
                          style={"--circumference: 251.33; --target-offset: #{seg.offset}; animation-delay: #{idx * 80}ms;"}
                          class="motion-safe:animate-donut-draw transition-all duration-200 hover:stroke-[13]"
                        />
                      <% end %>
                    </svg>
                    <div class="pointer-events-none absolute inset-0 flex flex-col items-center justify-center text-center">
                      <span class="text-[10px] font-semibold uppercase tracking-wider opacity-60">
                        Total
                      </span>
                      <span class="text-sm font-bold tabular-nums">
                        {format_money(@resumen.total)}
                      </span>
                    </div>
                  </div>
                </div>

                <%!-- Barras animadas por categoría --%>
                <div class="sm:col-span-7 space-y-3.5">
                  <%= for item <- @resumen.por_categoria do %>
                    <div class="group">
                      <div class="flex items-center justify-between text-sm mb-1.5">
                        <div class="flex items-center gap-2">
                          <span class={[
                            "inline-flex items-center gap-1 rounded-full border px-2.5 py-0.5 text-xs font-medium transition-transform duration-150 group-hover:scale-105",
                            categoria_badge_class(item.categoria)
                          ]}>
                            <.icon name={categoria_icon(item.categoria)} class="h-3 w-3" />
                            {item.categoria}
                          </span>
                          <span class="text-xs opacity-60 tabular-nums">
                            ({item.count})
                          </span>
                        </div>
                        <span class="font-semibold tabular-nums text-xs sm:text-sm">
                          {format_money(item.total)}
                          <span class="ml-1 font-normal opacity-60">
                            ({item.porcentaje}%)
                          </span>
                        </span>
                      </div>
                      <div class="h-2 w-full overflow-hidden rounded-full bg-base-200">
                        <div
                          class={[
                            "h-full rounded-full transition-all duration-700 ease-out",
                            categoria_bar_class(item.categoria)
                          ]}
                          style={"width: #{item.porcentaje}%"}
                        >
                        </div>
                      </div>
                    </div>
                  <% end %>
                </div>
              </div>
            <% end %>
          </div>
        </div>

        <%!-- Row 3: Tabla de gastos --%>
        <div
          id="listado-gastos"
          class="rounded-xl border border-base-content/[0.08] bg-base-100 p-5 card-highlight motion-safe:animate-fade-up"
        >
          <div class="flex flex-wrap items-center justify-between gap-2 mb-4">
            <div class="flex items-center gap-2">
              <h2 class="text-sm font-semibold tracking-tight">Listado de gastos</h2>
              <%= if @categoria_filtro != "" do %>
                <span class={[
                  "inline-flex items-center gap-1 rounded-full border px-2.5 py-0.5 text-xs font-medium",
                  categoria_badge_class(@categoria_filtro)
                ]}>
                  <.icon name={categoria_icon(@categoria_filtro)} class="h-3 w-3" />
                  {@categoria_filtro}
                </span>
              <% end %>
            </div>
            <span class="text-xs text-base-content/50 tabular-nums">
              Mostrando {length(@gastos)} {if length(@gastos) == 1, do: "gasto", else: "gastos"}
            </span>
          </div>

          <%= if @gastos == [] do %>
            <div class="flex flex-col items-center justify-center rounded-xl border border-dashed border-base-content/15 bg-base-200/40 p-10 text-center">
              <div class="mb-3 flex h-11 w-11 items-center justify-center rounded-xl bg-base-300/60 text-base-content/60">
                <.icon name="hero-inbox" class="h-5 w-5" />
              </div>
              <p class="text-sm font-medium">No hay gastos registrados para este filtro</p>
              <p class="text-xs text-base-content/55 mt-1">
                Prueba seleccionando otro mes o registra un nuevo gasto arriba.
              </p>
            </div>
          <% else %>
            <div class="overflow-x-auto">
              <table class="table w-full">
                <thead>
                  <tr class="text-[11px] font-medium uppercase tracking-wider text-base-content/45 border-b border-base-content/[0.07]">
                    <th>Fecha</th>
                    <th>Descripción</th>
                    <th>Categoría</th>
                    <th class="text-right">Monto</th>
                    <th class="text-right">Acciones</th>
                  </tr>
                </thead>
                <tbody class="divide-y divide-base-content/[0.05]">
                  <%= for gasto <- @gastos do %>
                    <tr
                      id={"gasto-#{gasto.id}"}
                      class={[
                        "group transition-colors duration-150 hover:bg-base-content/[0.03]",
                        if(@last_created_id == gasto.id,
                          do: "motion-safe:animate-row-highlight",
                          else: "motion-safe:animate-fade-up"
                        )
                      ]}
                    >
                      <td class="whitespace-nowrap text-xs text-base-content/60 tabular-nums">
                        {Date.to_string(gasto.fecha)}
                      </td>
                      <td class="text-sm font-medium">{gasto.descripcion}</td>
                      <td>
                        <span class={[
                          "inline-flex items-center gap-1 rounded-md border px-2 py-0.5 text-[11px] font-medium",
                          categoria_badge_class(gasto.categoria)
                        ]}>
                          <.icon name={categoria_icon(gasto.categoria)} class="h-3 w-3" />
                          {gasto.categoria}
                        </span>
                      </td>
                      <td class="text-right text-sm font-semibold whitespace-nowrap tabular-nums">
                        {format_money(gasto.monto)}
                      </td>
                      <td class="text-right whitespace-nowrap space-x-1 sm:opacity-65 sm:group-hover:opacity-100 transition-opacity duration-150">
                        <button
                          type="button"
                          phx-click="edit"
                          phx-value-id={gasto.id}
                          class="btn btn-xs btn-ghost rounded-lg active:scale-95 transition-transform"
                        >
                          Editar
                        </button>
                        <button
                          type="button"
                          phx-click="delete"
                          phx-value-id={gasto.id}
                          data-confirm="¿Seguro que deseas eliminar este gasto?"
                          class="btn btn-xs btn-ghost text-error hover:bg-error/10 rounded-lg active:scale-95 transition-transform"
                        >
                          Eliminar
                        </button>
                      </td>
                    </tr>
                  <% end %>
                </tbody>
              </table>
            </div>
          <% end %>
        </div>

        <%!-- Floating Bottom Dock estilo Fey Web --%>
        <nav
          aria-label="Navegación rápida"
          class="fixed bottom-5 left-1/2 -translate-x-1/2 z-40 flex items-center gap-1 rounded-full border border-base-content/10 bg-base-300/85 px-2.5 py-1.5 shadow-2xl backdrop-blur-xl"
        >
          <a
            href="#top"
            class="btn btn-ghost btn-xs rounded-full gap-1.5 text-base-content/75 hover:text-base-content"
          >
            <.icon name="hero-squares-2x2" class="h-3.5 w-3.5" />
            <span class="hidden sm:inline">Resumen</span>
          </a>
          <a
            href="#gasto-form"
            class="btn btn-ghost btn-xs rounded-full gap-1.5 text-base-content/75 hover:text-base-content"
          >
            <.icon name="hero-plus-circle" class="h-3.5 w-3.5" />
            <span class="hidden sm:inline">Nuevo</span>
          </a>
          <a
            href="#listado-gastos"
            class="btn btn-ghost btn-xs rounded-full gap-1.5 text-base-content/75 hover:text-base-content"
          >
            <.icon name="hero-list-bullet" class="h-3.5 w-3.5" />
            <span class="hidden sm:inline">Gastos</span>
          </a>
        </nav>
      </div>
    </Layouts.app>
    """
  end
end
