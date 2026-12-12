defmodule CaptionRelay.MixProject do
  use Mix.Project

  def project do
    [
      app: :caption_relay,
      version: "1.0.0",
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: [test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"]],
      test_coverage: [summary: [threshold: 65]]
    ]
  end

  def application do
    [mod: {CaptionRelay.Application, []}, extra_applications: [:logger, :crypto, :runtime_tools]]
  end

  defp deps do
    [
      {:phoenix, "1.8.18"},
      {:phoenix_live_view, "1.2.16"},
      {:phoenix_html, "4.4.0"},
      {:ecto_sql, "3.15.0"},
      {:postgrex, "0.23.0"},
      {:bandit, "1.16.0"},
      {:jason, "1.4.5"},
      {:lazy_html, "0.1.16", only: :test}
    ]
  end
end
