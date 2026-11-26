defmodule GastoRadar.Repo do
  use Ecto.Repo,
    otp_app: :gasto_radar,
    adapter: Ecto.Adapters.Postgres
end
