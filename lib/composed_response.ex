defmodule ComposedResponse do
  @moduledoc """
  A composable response builder for JSON APIs.

  ComposedResponse provides a clean, pipeline-friendly way to build structured
  API responses that include data payloads, flash messages, errors, and redirect
  locations.

  ## Usage

      alias ComposedResponse, as: CR

      CR.new()
      |> CR.set_data(%{user: user_data})
      |> CR.add_flash(:success, "Profile updated!")
      |> CR.to_map()

  ## Response Structure

  A composed response contains four fields:

    * `:data` - The main data payload (must be a map)
    * `:flash_messages` - A list of flash messages with severity levels
    * `:errors` - A list of error messages or error maps
    * `:redirect_location` - An optional redirect URL

  ## Flash Message Severities

  Supported severity levels: `:info`, `:warning`, `:error`, `:success`
  """

  require Logger

  @type severity :: :info | :warning | :error | :success
  @type flash_message :: %{severity: severity(), message: String.t()}
  @type error_message :: String.t() | %{form_target: atom(), msg: String.t()}

  @type t :: %__MODULE__{
          flash_messages: [flash_message()],
          errors: [error_message()],
          redirect_location: String.t() | nil,
          data: map() | nil
        }

  defstruct flash_messages: [], errors: [], redirect_location: nil, data: nil

  @doc """
  Creates a new empty ComposedResponse.

  ## Examples

      iex> ComposedResponse.new()
      %ComposedResponse{flash_messages: [], errors: [], redirect_location: nil, data: nil}

  """
  @spec new() :: t()
  def new, do: %__MODULE__{}

  @doc """
  Returns the ComposedResponse unchanged. Useful in pipelines where the input
  might already be a ComposedResponse.

  ## Examples

      iex> cr = ComposedResponse.new()
      iex> ComposedResponse.new(cr) == cr
      true

  """
  @spec new(t()) :: t()
  def new(%__MODULE__{} = cr), do: cr

  @doc """
  Wraps the ComposedResponse in a map with the key `:composed_response`.

  This is useful when passing through controller pipelines or view layers
  that expect a params map.

  ## Examples

      iex> cr = ComposedResponse.new()
      iex> ComposedResponse.wrap(cr)
      %{composed_response: %ComposedResponse{}}

  """
  @spec wrap(t()) :: %{composed_response: t()}
  def wrap(%__MODULE__{} = cr) do
    %{composed_response: cr}
  end

  @doc """
  Sets the redirect location.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.set_redirect("/dashboard")
      %ComposedResponse{redirect_location: "/dashboard"}

  """
  @spec set_redirect(t(), String.t()) :: t()
  def set_redirect(%__MODULE__{} = cr, location) when is_binary(location) do
    struct(cr, redirect_location: location)
  end

  @doc """
  Sets the data payload. Data must be a map.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.set_data(%{name: "Alice"})
      %ComposedResponse{data: %{name: "Alice"}}

  """
  @spec set_data(t(), map()) :: t()
  def set_data(%__MODULE__{} = cr, data) when is_map(data) do
    struct(cr, data: data)
  end

  @doc """
  Adds a flash message with the given severity.

  Supported severities: `:info`, `:warning`, `:error`, `:success`

  Invalid severities are logged as warnings and the response is returned unchanged.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.add_flash(:success, "Saved!")
      %ComposedResponse{flash_messages: [%{severity: :success, message: "Saved!"}]}

  """
  @spec add_flash(t(), severity(), String.t()) :: t()
  def add_flash(%__MODULE__{} = cr, severity, message) when is_atom(severity) do
    case severity do
      s when s in [:info, :warning, :error, :success] ->
        flash = %{severity: severity, message: message}
        struct(cr, flash_messages: [flash | cr.flash_messages])

      _ ->
        Logger.warning("Invalid flash message severity: #{inspect(severity)}")
        cr
    end
  end

  @doc """
  Adds a simple string error message.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.add_error("Something went wrong")
      %ComposedResponse{errors: ["Something went wrong"]}

  """
  @spec add_error(t(), String.t()) :: t()
  def add_error(%__MODULE__{} = cr, message) when is_binary(message) do
    struct(cr, errors: [message | cr.errors])
  end

  @doc """
  Adds an error message with a form target.

  This is useful for form validation where you want to associate an error
  with a specific field.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.add_error(:email, "is invalid")
      %ComposedResponse{errors: [%{form_target: :email, msg: "is invalid"}]}

  """
  @spec add_error(t(), atom(), String.t()) :: t()
  def add_error(%__MODULE__{} = cr, form_target, message)
      when is_atom(form_target) and is_binary(message) do
    error = %{form_target: form_target, msg: message}
    struct(cr, errors: [error | cr.errors])
  end

  @doc """
  Converts the ComposedResponse to a plain map suitable for JSON encoding.

  ## Examples

      iex> ComposedResponse.new()
      ...> |> ComposedResponse.set_data(%{id: 1})
      ...> |> ComposedResponse.to_map()
      %{data: %{id: 1}, flash_messages: [], errors: [], redirect_location: nil}

  """
  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{} = cr) do
    %{
      data: cr.data,
      flash_messages: Enum.reverse(cr.flash_messages),
      errors: Enum.reverse(cr.errors),
      redirect_location: cr.redirect_location
    }
  end

  @doc """
  Extracts a ComposedResponse from a wrapped map and converts it to a plain map.

  ## Examples

      iex> cr = ComposedResponse.new() |> ComposedResponse.set_data(%{id: 1})
      iex> ComposedResponse.unwrap_to_map(%{composed_response: cr})
      %{data: %{id: 1}, flash_messages: [], errors: [], redirect_location: nil}

  """
  @spec unwrap_to_map(%{composed_response: t()}) :: map()
  def unwrap_to_map(%{composed_response: cr}) do
    to_map(cr)
  end

  @doc """
  Checks if the response has any errors.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.has_errors?()
      false

      iex> ComposedResponse.new() |> ComposedResponse.add_error("oops") |> ComposedResponse.has_errors?()
      true

  """
  @spec has_errors?(t()) :: boolean()
  def has_errors?(%__MODULE__{errors: errors}), do: errors != []

  @doc """
  Checks if the response has any flash messages.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.has_flash?()
      false

  """
  @spec has_flash?(t()) :: boolean()
  def has_flash?(%__MODULE__{flash_messages: flash}), do: flash != []

  @doc """
  Checks if the response has a redirect location set.

  ## Examples

      iex> ComposedResponse.new() |> ComposedResponse.has_redirect?()
      false

  """
  @spec has_redirect?(t()) :: boolean()
  def has_redirect?(%__MODULE__{redirect_location: loc}), do: loc != nil
end
