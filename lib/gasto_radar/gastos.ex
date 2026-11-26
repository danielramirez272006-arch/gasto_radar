defmodule GastoRadar.Gastos do
  @moduledoc """
  Contexto de Gastos: CRUD completo y cálculo de resumen mensual.
  """
  import Ecto.Query, warn: false
  alias GastoRadar.Repo
  alias GastoRadar.Gastos.Gasto

  def categorias, do: Gasto.categorias()

  @doc """
  Lista gastos filtrando opcionalmente por mes ("YYYY-MM") y categoría.
  """
  def list_gastos(opts \\ []) do
    mes = Keyword.get(opts, :mes)
    categoria = Keyword.get(opts, :categoria)

    Gasto
    |> filter_by_month(mes)
    |> filter_by_categoria(categoria)
    |> order_by([g], desc: g.fecha, desc: g.inserted_at)
    |> Repo.all()
  end

  defp filter_by_month(query, nil), do: query
  defp filter_by_month(query, ""), do: query

  defp filter_by_month(query, year_month) do
    case parse_month_range(year_month) do
      {:ok, start_date, end_date} ->
        where(query, [g], g.fecha >= ^start_date and g.fecha <= ^end_date)

      :error ->
        query
    end
  end

  defp filter_by_categoria(query, nil), do: query
  defp filter_by_categoria(query, ""), do: query

  defp filter_by_categoria(query, categoria) do
    where(query, [g], g.categoria == ^categoria)
  end

  def get_gasto!(id), do: Repo.get!(Gasto, id)

  def create_gasto(attrs \\ %{}) do
    %Gasto{}
    |> Gasto.changeset(attrs)
    |> Repo.insert()
  end

  def update_gasto(%Gasto{} = gasto, attrs) do
    gasto
    |> Gasto.changeset(attrs)
    |> Repo.update()
  end

  def delete_gasto(%Gasto{} = gasto) do
    Repo.delete(gasto)
  end

  def change_gasto(%Gasto{} = gasto, attrs \\ %{}) do
    Gasto.changeset(gasto, attrs)
  end

  @doc """
  Calcula el total mensual, cantidad de registros y desglose por categoría
  para un mes en formato "YYYY-MM".
  """
  def resumen_mensual(year_month) do
    gastos = list_gastos(mes: year_month)

    total =
      Enum.reduce(gastos, Decimal.new("0.00"), fn g, acc ->
        Decimal.add(acc, g.monto)
      end)

    count = length(gastos)

    por_categoria =
      gastos
      |> Enum.group_by(& &1.categoria)
      |> Enum.map(fn {categoria, items} ->
        subtotal =
          Enum.reduce(items, Decimal.new("0.00"), fn item, acc ->
            Decimal.add(acc, item.monto)
          end)

        porcentaje =
          if Decimal.compare(total, Decimal.new("0")) == :gt do
            subtotal
            |> Decimal.div(total)
            |> Decimal.mult(100)
            |> Decimal.round(1)
            |> Decimal.to_float()
          else
            0.0
          end

        %{
          categoria: categoria,
          total: subtotal,
          count: length(items),
          porcentaje: porcentaje
        }
      end)
      |> Enum.sort_by(&Decimal.to_float(&1.total), :desc)

    %{
      total: total,
      count: count,
      por_categoria: por_categoria
    }
  end

  defp parse_month_range(year_month) do
    with [year_str, month_str] <- String.split(year_month, "-"),
         {year, ""} <- Integer.parse(year_str),
         {month, ""} <- Integer.parse(month_str),
         {:ok, start_date} <- Date.new(year, month, 1) do
      end_date = Date.end_of_month(start_date)
      {:ok, start_date, end_date}
    else
      _ -> :error
    end
  end
end
