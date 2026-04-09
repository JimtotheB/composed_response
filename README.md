# ComposedResponse

[![Hex.pm](https://img.shields.io/hexpm/v/composed_response.svg)](https://hex.pm/packages/composed_response)
[![Documentation](https://img.shields.io/badge/docs-hexdocs-blue.svg)](https://hexdocs.pm/composed_response)

A composable response builder for Elixir JSON APIs. Build structured responses with data payloads, flash messages, errors, and redirects using a clean pipeline syntax.

## Installation

Add `composed_response` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:composed_response, "~> 0.1.0"}
  ]
end
```

## Usage

### Basic Usage

```elixir
alias ComposedResponse, as: CR

# Build a response with data
response = CR.new()
|> CR.set_data(%{user: %{name: "Alice", email: "alice@example.com"}})
|> CR.add_flash(:success, "Profile loaded!")
|> CR.to_map()

# Result:
# %{
#   data: %{user: %{name: "Alice", email: "alice@example.com"}},
#   flash_messages: [%{severity: :success, message: "Profile loaded!"}],
#   errors: [],
#   redirect_location: nil
# }
```

### Response Structure

Every composed response contains four fields:

| Field | Type | Description |
|-------|------|-------------|
| `data` | `map \| nil` | The main data payload |
| `flash_messages` | `list` | Flash messages with severity levels |
| `errors` | `list` | Error messages (strings or maps with form targets) |
| `redirect_location` | `string \| nil` | Optional redirect URL |

### Flash Messages

Support for four severity levels:

```elixir
CR.new()
|> CR.add_flash(:info, "FYI...")
|> CR.add_flash(:success, "It worked!")
|> CR.add_flash(:warning, "Be careful...")
|> CR.add_flash(:error, "Something went wrong!")
```

### Error Handling

Add simple string errors or errors with form field targets:

```elixir
# Simple error
CR.new()
|> CR.add_error("Something went wrong")

# Error with form target (useful for form validation)
CR.new()
|> CR.add_error(:email, "is already taken")
|> CR.add_error(:password, "must be at least 8 characters")
```

### Redirects

```elixir
CR.new()
|> CR.set_data(%{message: "Created successfully"})
|> CR.set_redirect("/dashboard")
```

### Predicate Functions

Check the state of a response:

```elixir
cr = CR.new() |> CR.add_error("oops")

CR.has_errors?(cr)    # => true
CR.has_flash?(cr)     # => false
CR.has_redirect?(cr)  # => false
```

## Phoenix Integration

When Phoenix is available, you can use the `ComposedResponse.Phoenix` module:

```elixir
defmodule MyAppWeb.UserController do
  use MyAppWeb, :controller
  import ComposedResponse.Phoenix

  alias ComposedResponse, as: CR

  def show(conn, %{"id" => id}) do
    user = Users.get_user!(id)

    CR.new()
    |> CR.set_data(%{user: user})
    |> CR.add_flash(:success, "User loaded")
    |> send_composed_response(conn)
  end

  def create(conn, params) do
    case Users.create_user(params) do
      {:ok, user} ->
        CR.new()
        |> CR.set_data(%{user: user})
        |> CR.set_redirect("/users/#{user.id}")
        |> CR.add_flash(:success, "User created!")
        |> send_composed_response(conn, 201)

      {:error, changeset} ->
        CR.new()
        |> add_changeset_errors(changeset)
        |> CR.add_flash(:error, "Please fix the errors below")
        |> send_composed_response(conn, 422)
    end
  end

  defp add_changeset_errors(cr, changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, _opts} -> msg end)
    |> Enum.reduce(cr, fn {field, messages}, acc ->
      Enum.reduce(messages, acc, fn msg, inner_acc ->
        CR.add_error(inner_acc, field, msg)
      end)
    end)
  end
end
```

### Wrapping for Views

If you're passing through Phoenix view layers:

```elixir
# In controller
CR.new()
|> CR.set_data(%{users: users})
|> CR.wrap()  # Returns %{composed_response: %ComposedResponse{}}

# In JSON view
def render("index.json", %{composed_response: cr}) do
  ComposedResponse.to_map(cr)
end

# Or use the helper
def render("index.json", assigns) do
  ComposedResponse.unwrap_to_map(assigns)
end
```

## Frontend Integration

The response format is designed to be easily consumed by frontend applications:

```typescript
interface ComposedResponse<T> {
  data: T | null;
  flash_messages: Array<{
    severity: 'info' | 'warning' | 'error' | 'success';
    message: string;
  }>;
  errors: Array<string | { form_target: string; msg: string }>;
  redirect_location: string | null;
}
```

Example React handler:

```typescript
async function handleApiResponse<T>(response: ComposedResponse<T>) {
  // Handle flash messages
  for (const flash of response.flash_messages) {
    showToast(flash.message, flash.severity);
  }

  // Handle redirect
  if (response.redirect_location) {
    router.push(response.redirect_location);
    return;
  }

  // Handle errors
  if (response.errors.length > 0) {
    for (const error of response.errors) {
      if (typeof error === 'string') {
        showError(error);
      } else {
        setFieldError(error.form_target, error.msg);
      }
    }
  }

  return response.data;
}
```

## License

MIT License. See [LICENSE](LICENSE) for details.
