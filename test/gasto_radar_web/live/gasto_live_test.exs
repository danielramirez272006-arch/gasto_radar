defmodule GastoRadarWeb.GastoLiveTest do
  use GastoRadarWeb.ConnCase

  import Phoenix.LiveViewTest

  alias GastoRadar.Gastos

  test "renderiza dashboard y permite crear, editar y eliminar un gasto", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#gasto-form")

    # Crear gasto
    today = Date.to_string(Date.utc_today())

    view
    |> form("#gasto-form",
      gasto: %{
        descripcion: "Café de la mañana",
        monto: "65.00",
        fecha: today,
        categoria: "Alimentación"
      }
    )
    |> render_submit()

    assert render(view) =~ "Café de la mañana"

    [gasto] = Gastos.list_gastos()
    assert has_element?(view, "#gasto-#{gasto.id}")

    # Editar gasto
    view
    |> element("#gasto-#{gasto.id} button", "Editar")
    |> render_click()

    view
    |> form("#gasto-form", gasto: %{descripcion: "Café y pan", monto: "80.00"})
    |> render_submit()

    assert render(view) =~ "Café y pan"

    # Eliminar gasto
    view
    |> element("#gasto-#{gasto.id} button", "Eliminar")
    |> render_click()

    refute has_element?(view, "#gasto-#{gasto.id}")
  end
end
