defmodule GastoRadar.Gastos.Gasto do
  @moduledoc """
  Esquema Ecto para un gasto personal.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @categorias [
    "Alimentación",
    "Transporte",
    "Vivienda",
    "Servicios",
    "Salud",
    "Entretenimiento",
    "Otros"
  ]

  schema "gastos" do
    field :descripcion, :string
    field :monto, :decimal
    field :fecha, :date
    field :categoria, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def categorias, do: @categorias

  @doc """
  Valida y construye el changeset de un gasto.
  """
  def changeset(gasto, attrs) do
    gasto
    |> cast(attrs, [:descripcion, :monto, :fecha, :categoria])
    |> validate_required([:descripcion, :monto, :fecha, :categoria],
      message: "es obligatorio"
    )
    |> validate_length(:descripcion, min: 2, max: 120)
    |> validate_number(:monto, greater_than: 0, message: "debe ser mayor a 0")
    |> validate_inclusion(:categoria, @categorias, message: "no es válida")
  end
end
