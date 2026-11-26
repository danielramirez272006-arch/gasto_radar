defmodule GastoRadarWeb.PageController do
  use GastoRadarWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
