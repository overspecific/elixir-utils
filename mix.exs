defmodule Overspecific.Utils.MixProject do
  use Mix.Project

  def project do
    [
      app: :overspecific_utils,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      assay: [
        dialyzer: [
          apps: [:project_plus_deps, :mix],
          warning_apps: [:project]
        ]
      ]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:assay, "~> 0.6", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      preflight: [
        "compile --warnings-as-errors",
        "deps.unlock --unused",
        "format",
        "credo --all",
        "assay"
      ],
      precommit: ["preflight", "test"]
    ]
  end
end
