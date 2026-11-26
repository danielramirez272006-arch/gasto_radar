defmodule GastoRadar.GastosTest do
  use GastoRadar.DataCase

  alias GastoRadar.Gastos
  alias GastoRadar.Gastos.Gasto

  describe "gastos CRUD y resumen mensual" do
    @valid_attrs %{
      descripcion: "Supermercado",
      monto: "450.50",
      fecha: ~D[2026-11-15],
      categoria: "Alimentación"
    }

    test "create_gasto/1 con datos válidos crea el gasto" do
      assert {:ok, %Gasto{} = gasto} = Gastos.create_gasto(@valid_attrs)
      assert gasto.descripcion == "Supermercado"
      assert Decimal.equal?(gasto.monto, Decimal.new("450.50"))
      assert gasto.fecha == ~D[2026-11-15]
      assert gasto.categoria == "Alimentación"
    end

    test "create_gasto/1 con monto <= 0 o categoría inválida falla" do
      assert {:error, changeset} =
               Gastos.create_gasto(%{
                 descripcion: "Prueba",
                 monto: "0",
                 fecha: ~D[2026-11-15],
                 categoria: "Invalida"
               })

      assert %{monto: [_], categoria: [_]} = errors_on(changeset)
    end

    test "update_gasto/2 actualiza los campos correctamente" do
      {:ok, gasto} = Gastos.create_gasto(@valid_attrs)
      assert {:ok, %Gasto{} = updated} = Gastos.update_gasto(gasto, %{monto: "500.00"})
      assert Decimal.equal?(updated.monto, Decimal.new("500.00"))
    end

    test "delete_gasto/1 elimina el gasto" do
      {:ok, gasto} = Gastos.create_gasto(@valid_attrs)
      assert {:ok, %Gasto{}} = Gastos.delete_gasto(gasto)
      assert_raise Ecto.NoResultsError, fn -> Gastos.get_gasto!(gasto.id) end
    end

    test "resumen_mensual/1 calcula total y desglose por categoría del mes" do
      {:ok, _} =
        Gastos.create_gasto(%{
          descripcion: "Despensa",
          monto: "300.00",
          fecha: ~D[2026-11-10],
          categoria: "Alimentación"
        })

      {:ok, _} =
        Gastos.create_gasto(%{
          descripcion: "Metro",
          monto: "100.00",
          fecha: ~D[2026-11-12],
          categoria: "Transporte"
        })

      {:ok, _} =
        Gastos.create_gasto(%{
          descripcion: "Mes pasado",
          monto: "999.00",
          fecha: ~D[2026-10-20],
          categoria: "Otros"
        })

      resumen = Gastos.resumen_mensual("2026-11")
      assert Decimal.equal?(resumen.total, Decimal.new("400.00"))
      assert resumen.count == 2
      assert length(resumen.por_categoria) == 2
      assert hd(resumen.por_categoria).categoria == "Alimentación"
    end
  end
end
