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

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="space-y-8">
        <%!-- Encabezado y filtros --%>
        <div class="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
          <div>
            <h1 class="text-2xl font-bold tracking-tight">Control de gastos personales</h1>
            <p class="text-sm opacity-70">
              Registra tus gastos diarios y consulta el total mensual por categoría.
            </p>
          </div>

          <form id="filter-form" phx-change="filter" class="flex flex-wrap items-center gap-3">
            <div>
              <label class="label py-0 text-xs font-medium">Mes</label>
              <input
                type="month"
                name="mes"
                value={@mes}
                class="input input-bordered input-sm"
              />
            </div>
            <div>
              <label class="label py-0 text-xs font-medium">Categoría</label>
              <select name="categoria" class="select select-bordered select-sm">
                <option value="" selected={@categoria_filtro == ""}>Todas</option>
                <%= for cat <- Gastos.categorias() do %>
                  <option value={cat} selected={@categoria_filtro == cat}>{cat}</option>
                <% end %>
              </select>
            </div>
          </form>
        </div>

        <%!-- Tarjetas de resumen mensual --%>
        <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <div class="card bg-base-200 p-4 shadow-sm">
            <span class="text-xs font-medium uppercase opacity-70">Total del mes</span>
            <span class="mt-1 text-2xl font-bold text-primary">
              {format_money(@resumen.total)}
            </span>
          </div>
          <div class="card bg-base-200 p-4 shadow-sm">
            <span class="text-xs font-medium uppercase opacity-70">Registros en el mes</span>
            <span class="mt-1 text-2xl font-bold">{@resumen.count}</span>
          </div>
          <div class="card bg-base-200 p-4 shadow-sm">
            <span class="text-xs font-medium uppercase opacity-70">Mayor categoría</span>
            <span class="mt-1 text-lg font-semibold">
              {case List.first(@resumen.por_categoria) do
                nil -> "—"
                top -> "#{top.categoria} (#{format_money(top.total)})"
              end}
            </span>
          </div>
        </div>

        <%!-- Desglose por categoría --%>
        <%= if @resumen.por_categoria != [] do %>
          <div class="card bg-base-200 p-4 shadow-sm space-y-3">
            <h2 class="text-sm font-semibold uppercase tracking-wide opacity-75">
              Desglose por categoría ({@mes})
            </h2>
            <div class="space-y-2">
              <%= for item <- @resumen.por_categoria do %>
                <div>
                  <div class="flex justify-between text-sm mb-1">
                    <span class="font-medium">
                      {item.categoria}
                      <span class="opacity-60 text-xs">({item.count})</span>
                    </span>
                    <span class="font-semibold">
                      {format_money(item.total)} ({item.porcentaje}%)
                    </span>
                  </div>
                  <progress
                    class="progress progress-primary w-full"
                    value={item.porcentaje}
                    max="100"
                  ></progress>
                </div>
              <% end %>
            </div>
          </div>
        <% end %>

        <%!-- Formulario Crear / Editar --%>
        <div class="card bg-base-200 p-5 shadow-sm">
          <div class="flex items-center justify-between mb-4">
            <h2 class="text-lg font-semibold">
              {if @editing_gasto, do: "Editar gasto", else: "Nuevo gasto"}
            </h2>
            <%= if @editing_gasto do %>
              <button type="button" phx-click="cancel_edit" class="btn btn-ghost btn-xs">
                Cancelar edición
              </button>
            <% end %>
          </div>

          <.form
            for={@form}
            id="gasto-form"
            phx-change="validate"
            phx-submit="save"
            class="grid grid-cols-1 gap-4 sm:grid-cols-2"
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

            <div class="sm:col-span-2 flex justify-end gap-2">
              <button type="submit" class="btn btn-primary">
                {if @editing_gasto, do: "Guardar cambios", else: "Agregar gasto"}
              </button>
            </div>
          </.form>
        </div>

        <%!-- Tabla de gastos --%>
        <div class="card bg-base-200 p-5 shadow-sm overflow-x-auto">
          <h2 class="text-lg font-semibold mb-4">
            Listado de gastos
            <%= if @categoria_filtro != "" do %>
              <span class="badge badge-outline ml-2">{@categoria_filtro}</span>
            <% end %>
          </h2>

          <%= if @gastos == [] do %>
            <p class="text-sm opacity-70 py-6 text-center">
              No hay gastos registrados para este filtro.
            </p>
          <% else %>
            <table class="table table-zebra w-full">
              <thead>
                <tr>
                  <th>Fecha</th>
                  <th>Descripción</th>
                  <th>Categoría</th>
                  <th class="text-right">Monto</th>
                  <th class="text-right">Acciones</th>
                </tr>
              </thead>
              <tbody>
                <%= for gasto <- @gastos do %>
                  <tr id={"gasto-#{gasto.id}"}>
                    <td class="whitespace-nowrap text-sm">{Date.to_string(gasto.fecha)}</td>
                    <td class="font-medium">{gasto.descripcion}</td>
                    <td>
                      <span class="badge badge-sm badge-ghost">{gasto.categoria}</span>
                    </td>
                    <td class="text-right font-semibold whitespace-nowrap">
                      {format_money(gasto.monto)}
                    </td>
                    <td class="text-right whitespace-nowrap space-x-1">
                      <button
                        type="button"
                        phx-click="edit"
                        phx-value-id={gasto.id}
                        class="btn btn-xs btn-outline"
                      >
                        Editar
                      </button>
                      <button
                        type="button"
                        phx-click="delete"
                        phx-value-id={gasto.id}
                        data-confirm="¿Seguro que deseas eliminar este gasto?"
                        class="btn btn-xs btn-error btn-outline"
                      >
                        Eliminar
                      </button>
                    </td>
                  </tr>
                <% end %>
              </tbody>
            </table>
          <% end %>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
