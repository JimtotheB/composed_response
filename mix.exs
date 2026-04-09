defmodule ComposedResponse.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/JimtotheB/composed_response"

  def project do
    [
      app: :composed_response,
      version: @version,
      elixir: "~> 1.14",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      name: "ComposedResponse",
      source_url: @source_url
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:phoenix, "~> 1.7", optional: true},
      {:jason, "~> 1.4", optional: true},
      {:ex_doc, "~> 0.31", only: :dev, runtime: false}
    ]
  end

  defp description do
    """
    A composable response builder for JSON APIs. Build structured responses with
    data payloads, flash messages, errors, and redirects using a clean pipeline syntax.
    """
  end

  defp package do
    [
      name: "composed_response",
      files: ~w(lib .formatter.exs mix.exs README.md LICENSE),
      licenses: ["MIT"],
      links: %{
        "GitHub" => @source_url
      }
    ]
  end

  defp docs do
    [
      main: "ComposedResponse",
      extras: ["README.md"]
    ]
  end
end
