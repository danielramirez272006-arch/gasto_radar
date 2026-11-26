defmodule GastoRadarWeb.PageControllerTest do
  use GastoRadarWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Control de gastos personales"
  end
end
