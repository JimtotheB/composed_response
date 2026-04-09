if Code.ensure_loaded?(Phoenix.Controller) do
  defmodule ComposedResponse.Phoenix do
    @moduledoc """
    Phoenix integration for ComposedResponse.

    This module provides helpers for sending ComposedResponse structs as JSON
    responses in Phoenix controllers.

    ## Usage in Controllers

        defmodule MyAppWeb.UserController do
          use MyAppWeb, :controller
          import ComposedResponse.Phoenix

          def show(conn, %{"id" => id}) do
            user = Users.get_user!(id)

            ComposedResponse.new()
            |> ComposedResponse.set_data(%{user: user})
            |> ComposedResponse.add_flash(:success, "User loaded")
            |> send_composed_response(conn)
          end
        end

    """

    @doc """
    Sends the ComposedResponse as a JSON response.

    Converts the ComposedResponse to a map and sends it via `Phoenix.Controller.json/2`.

    ## Examples

        ComposedResponse.new()
        |> ComposedResponse.set_data(%{status: "ok"})
        |> send_composed_response(conn)

    """
    @spec send_composed_response(ComposedResponse.t(), Plug.Conn.t()) :: Plug.Conn.t()
    def send_composed_response(%ComposedResponse{} = cr, conn) do
      conn
      |> Phoenix.Controller.json(ComposedResponse.to_map(cr))
    end

    @doc """
    Sends the ComposedResponse as a JSON response with a specific status code.

    ## Examples

        ComposedResponse.new()
        |> ComposedResponse.add_error("Not found")
        |> send_composed_response(conn, 404)

    """
    @spec send_composed_response(ComposedResponse.t(), Plug.Conn.t(), integer()) :: Plug.Conn.t()
    def send_composed_response(%ComposedResponse{} = cr, conn, status) do
      conn
      |> Plug.Conn.put_status(status)
      |> Phoenix.Controller.json(ComposedResponse.to_map(cr))
    end
  end
end
