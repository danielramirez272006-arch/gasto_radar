defmodule GastoRadarWeb.Router do
  use GastoRadarWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {GastoRadarWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", GastoRadarWeb do
    pipe_through :browser

    live "/", GastoLive.Index, :index
  end

  # Other scopes may use custom stacks.
  # scope "/api", GastoRadarWeb do
  #   pipe_through :api
  # end
end
