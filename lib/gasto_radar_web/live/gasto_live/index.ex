defmodule GastoRadarWeb.GastoLive.Index do
  use GastoRadarWeb, :live_view

  alias GastoRadar.Gastos
  alias GastoRadar.Gastos.Gasto

  @impl true
  def mount(_params, _session, socket) do
    current_month = Calendar.strftime(Date.utc_today(), "%Y-%m")

    socket =
      socket
      |> assign(:mes, current_month)
      |> assign(:categoria_filtro, "")
      |> assign(:editing_gasto, nil)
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
          {:ok, _gasto} ->
            {:noreply,
             socket
             |> put_flash(:info, "Gasto registrado correctamente.")
             |> reset_form()
             |> load_data()}

          {:error, changeset} ->
            {:noreply, assign(socket, :form, to_form(changeset))}
        end

      gasto ->
        case Gastos.update_gasto(gasto, gasto_params) do
          {:ok, _gasto} ->
            {:noreply,
             socket
             |> put_flash(:info, "Gasto actualizado correctamente.")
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
  end

  defp reset_form(socket) do
    socket
    |> assign(:editing_gasto, nil)
    |> assign(:form, to_form(Gastos.change_gasto(%Gasto{fecha: Date.utc_today()})))
  end

  defp format_money(decimal) do
    "$#{Decimal.round(decimal, 2) |> Decimal.to_string()}"
  end

  defp promedio_gasto(%{count: 0}), do: Decimal.new("0.00")

  defp promedio_gasto(%{total: total, count: count}) do
    Decimal.div(total, Decimal.new(count))
  end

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
      <div class="space-y-6">
        <%!-- Encabezado y filtros --%>
        <div class="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between motion-safe:animate-fade-up">
          <div>
            <h1 class="text-2xl sm:text-3xl font-bold tracking-tight">
              Control de gastos personales
            </h1>
            <p class="mt-1 text-sm opacity-70">
              Registra tus gastos diarios, filtra por categoría y visualiza tu resumen mensual.
            </p>
          </div>

          <form
            id="filter-form"
            phx-change="filter"
            class="flex flex-wrap items-center gap-3 rounded-2xl border border-base-300/80 bg-base-200/60 p-3 shadow-xs"
          >
            <div>
              <label class="block text-[11px] font-semibold uppercase tracking-wider opacity-60 mb-1">
                Mes
              </label>
              <input
                type="month"
                name="mes"
                value={@mes}
                class="input input-bordered input-sm rounded-xl tabular-nums"
              />
            </div>
            <div>
              <label class="block text-[11px] font-semibold uppercase tracking-wider opacity-60 mb-1">
                Categoría
              </label>
              <select name="categoria" class="select select-bordered select-sm rounded-xl">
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
          <div class="rounded-2xl border border-base-300/80 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:shadow-md motion-safe:animate-fade-up">
            <div class="flex items-center justify-between">
              <span class="text-xs font-semibold uppercase tracking-wider opacity-60">
                Total del mes
              </span>
              <span class="rounded-xl bg-primary/12 p-2 text-primary">
                <.icon name="hero-banknotes" class="h-5 w-5" />
              </span>
            </div>
            <p class="mt-3 text-2xl sm:text-3xl font-bold tracking-tight tabular-nums text-primary">
              {format_money(@resumen.total)}
            </p>
            <p class="mt-1 text-xs opacity-60 tabular-nums">Periodo {@mes}</p>
          </div>

          <div
            class="rounded-2xl border border-base-300/80 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:shadow-md motion-safe:animate-fade-up"
            style="animation-delay: 50ms;"
          >
            <div class="flex items-center justify-between">
              <span class="text-xs font-semibold uppercase tracking-wider opacity-60">
                Movimientos
              </span>
              <span class="rounded-xl bg-sky-500/12 p-2 text-sky-600 dark:text-sky-400">
                <.icon name="hero-receipt-percent" class="h-5 w-5" />
              </span>
            </div>
            <p class="mt-3 text-2xl sm:text-3xl font-bold tracking-tight tabular-nums">
              {@resumen.count}
            </p>
            <p class="mt-1 text-xs opacity-60">Gastos registrados</p>
          </div>

          <div
            class="rounded-2xl border border-base-300/80 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:shadow-md motion-safe:animate-fade-up"
            style="animation-delay: 100ms;"
          >
            <div class="flex items-center justify-between">
              <span class="text-xs font-semibold uppercase tracking-wider opacity-60">
                Promedio
              </span>
              <span class="rounded-xl bg-emerald-500/12 p-2 text-emerald-600 dark:text-emerald-400">
                <.icon name="hero-calculator" class="h-5 w-5" />
              </span>
            </div>
            <p class="mt-3 text-2xl sm:text-3xl font-bold tracking-tight tabular-nums">
              {format_money(promedio_gasto(@resumen))}
            </p>
            <p class="mt-1 text-xs opacity-60">Por cada registro</p>
          </div>

          <div
            class="rounded-2xl border border-base-300/80 bg-base-100 p-5 shadow-xs transition-all duration-200 ease-out hover:-translate-y-0.5 hover:shadow-md motion-safe:animate-fade-up"
            style="animation-delay: 150ms;"
          >
            <div class="flex items-center justify-between">
              <span class="text-xs font-semibold uppercase tracking-wider opacity-60">
                Mayor categoría
              </span>
              <span class="rounded-xl bg-amber-500/12 p-2 text-amber-600 dark:text-amber-400">
                <.icon name="hero-trophy" class="h-5 w-5" />
              </span>
            </div>
            <p class="mt-3 text-lg font-bold tracking-tight truncate">
              {case List.first(@resumen.por_categoria) do
                nil -> "—"
                top -> top.categoria
              end}
            </p>
            <p class="mt-1 text-xs opacity-60 tabular-nums">
              {case List.first(@resumen.por_categoria) do
                nil -> "Sin gastos en el mes"
                top -> "#{format_money(top.total)} (#{top.porcentaje}%)"
              end}
            </p>
          </div>
        </div>

        <%!-- Row 2: Grid asimétrico (Formulario Quick-Add + Desglose por categoría) --%>
        <div class="grid grid-cols-1 gap-6 lg:grid-cols-12">
          <%!-- Formulario Crear / Editar --%>
          <div class="lg:col-span-5 rounded-2xl border border-base-300/80 bg-base-100 p-5 sm:p-6 shadow-xs motion-safe:animate-fade-up">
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

              <div class="sm:col-span-2">
                <.input
                  field={@form[:categoria]}
                  type="select"
                  label="Categoría"
                  prompt="Selecciona una categoría"
                  options={Gastos.categorias()}
                />
              </div>

              <div class="sm:col-span-2 pt-2">
                <button
                  type="submit"
                  phx-disable-with="Guardando..."
                  class="btn btn-primary w-full rounded-xl transition-transform duration-150 active:scale-[0.98]"
                >
                  <.icon
                    name={if @editing_gasto, do: "hero-check", else: "hero-plus"}
                    class="h-4 w-4"
                  />
                  {if @editing_gasto, do: "Guardar cambios", else: "Agregar gasto"}
                </button>
              </div>
            </.form>
          </div>

          <%!-- Desglose por categoría animado --%>
          <div class="lg:col-span-7 rounded-2xl border border-base-300/80 bg-base-100 p-5 sm:p-6 shadow-xs motion-safe:animate-fade-up">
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
              <div class="flex flex-col items-center justify-center py-12 text-center opacity-60">
                <.icon name="hero-chart-pie" class="h-10 w-10 mb-2 opacity-50" />
                <p class="text-sm font-medium">Sin gastos en {@mes}</p>
                <p class="text-xs mt-1">
                  Registra un gasto para ver el desglose animado por categoría.
                </p>
              </div>
            <% else %>
              <div class="space-y-4">
                <%= for item <- @resumen.por_categoria do %>
                  <div class="group">
                    <div class="flex items-center justify-between text-sm mb-1.5">
                      <div class="flex items-center gap-2">
                        <span class={[
                          "inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-medium",
                          categoria_badge_class(item.categoria)
                        ]}>
                          {item.categoria}
                        </span>
                        <span class="text-xs opacity-60 tabular-nums">
                          {item.count} {if item.count == 1, do: "registro", else: "registros"}
                        </span>
                      </div>
                      <span class="font-semibold tabular-nums">
                        {format_money(item.total)}
                        <span class="ml-1 text-xs font-normal opacity-60">
                          ({item.porcentaje}%)
                        </span>
                      </span>
                    </div>
                    <div class="h-2.5 w-full overflow-hidden rounded-full bg-base-200">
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
            <% end %>
          </div>
        </div>

        <%!-- Row 3: Tabla de gastos --%>
        <div class="rounded-2xl border border-base-300/80 bg-base-100 p-5 sm:p-6 shadow-xs motion-safe:animate-fade-up">
          <div class="flex flex-wrap items-center justify-between gap-2 mb-4">
            <div class="flex items-center gap-2">
              <h2 class="text-lg font-semibold">Listado de gastos</h2>
              <%= if @categoria_filtro != "" do %>
                <span class={[
                  "inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-medium",
                  categoria_badge_class(@categoria_filtro)
                ]}>
                  {@categoria_filtro}
                </span>
              <% end %>
            </div>
            <span class="text-xs opacity-60 tabular-nums">
              Mostrando {length(@gastos)} {if length(@gastos) == 1, do: "gasto", else: "gastos"}
            </span>
          </div>

          <%= if @gastos == [] do %>
            <div class="flex flex-col items-center justify-center py-10 text-center opacity-60">
              <.icon name="hero-inbox" class="h-10 w-10 mb-2 opacity-50" />
              <p class="text-sm font-medium">No hay gastos registrados para este filtro.</p>
            </div>
          <% else %>
            <div class="overflow-x-auto">
              <table class="table w-full">
                <thead>
                  <tr class="text-xs uppercase tracking-wider opacity-60">
                    <th>Fecha</th>
                    <th>Descripción</th>
                    <th>Categoría</th>
                    <th class="text-right">Monto</th>
                    <th class="text-right">Acciones</th>
                  </tr>
                </thead>
                <tbody>
                  <%= for gasto <- @gastos do %>
                    <tr
                      id={"gasto-#{gasto.id}"}
                      class="group transition-colors duration-150 hover:bg-base-200/60 motion-safe:animate-fade-up"
                    >
                      <td class="whitespace-nowrap text-sm opacity-75 tabular-nums">
                        {Date.to_string(gasto.fecha)}
                      </td>
                      <td class="font-medium">{gasto.descripcion}</td>
                      <td>
                        <span class={[
                          "inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-medium",
                          categoria_badge_class(gasto.categoria)
                        ]}>
                          {gasto.categoria}
                        </span>
                      </td>
                      <td class="text-right font-semibold whitespace-nowrap tabular-nums">
                        {format_money(gasto.monto)}
                      </td>
                      <td class="text-right whitespace-nowrap space-x-1 sm:opacity-70 sm:group-hover:opacity-100 transition-opacity duration-150">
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
      </div>
    </Layouts.app>
    """
  end
end
