defmodule GastoRadar.Repo.Migrations.CreateGastos do
  use Ecto.Migration

  def change do
    create table(:gastos) do
      add :descripcion, :string, null: false
      add :monto, :decimal, precision: 10, scale: 2, null: false
      add :fecha, :date, null: false
      add :categoria, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:gastos, [:fecha])
    create index(:gastos, [:categoria])
  end
end
