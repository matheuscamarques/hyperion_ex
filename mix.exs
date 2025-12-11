defmodule HyperionEx.MixProject do
  use Mix.Project

  def project do
    [
      app: :hyperion_ex, # CORRIGIDO: Nome da aplicação consistente
      version: "0.1.0",
      elixir: "~> 1.19.4",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  # Função 'application' que aponta para o supervisor
  def application do
    [
      mod: {HyperionEx.Application, []},
      extra_applications: [:logger, :tds, :jason] # CORRIGIDO: :tds e :jason adicionados
    ]
  end

  defp deps do
    [
      {:broadway, "~> 1.2.1"},
      {:broadway_kafka, "~> 0.4.4"},
      {:ecto, "~> 3.13.5"},
      {:ecto_sql, "~> 3.13.3"},
      {:tds, "~> 2.3.6"}, # Driver SQL Server
      {:redix, "~> 1.5.3"},
      {:jason, "~> 1.4.4"},
    ]
  end
end
