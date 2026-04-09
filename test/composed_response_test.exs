defmodule ComposedResponseTest do
  use ExUnit.Case, async: true
  import ExUnit.CaptureLog
  doctest ComposedResponse

  alias ComposedResponse, as: CR

  describe "new/0" do
    test "creates an empty response" do
      cr = CR.new()
      assert cr.flash_messages == []
      assert cr.errors == []
      assert cr.redirect_location == nil
      assert cr.data == nil
    end
  end

  describe "new/1" do
    test "returns existing ComposedResponse unchanged" do
      cr = CR.new() |> CR.set_data(%{id: 1})
      assert CR.new(cr) == cr
    end
  end

  describe "set_data/2" do
    test "sets the data field" do
      cr = CR.new() |> CR.set_data(%{name: "Alice", age: 30})
      assert cr.data == %{name: "Alice", age: 30}
    end

    test "overwrites existing data" do
      cr =
        CR.new()
        |> CR.set_data(%{old: "data"})
        |> CR.set_data(%{new: "data"})

      assert cr.data == %{new: "data"}
    end
  end

  describe "set_redirect/2" do
    test "sets the redirect location" do
      cr = CR.new() |> CR.set_redirect("/dashboard")
      assert cr.redirect_location == "/dashboard"
    end
  end

  describe "add_flash/3" do
    test "adds info flash message" do
      cr = CR.new() |> CR.add_flash(:info, "Information")
      assert [%{severity: :info, message: "Information"}] = cr.flash_messages
    end

    test "adds warning flash message" do
      cr = CR.new() |> CR.add_flash(:warning, "Warning!")
      assert [%{severity: :warning, message: "Warning!"}] = cr.flash_messages
    end

    test "adds error flash message" do
      cr = CR.new() |> CR.add_flash(:error, "Error!")
      assert [%{severity: :error, message: "Error!"}] = cr.flash_messages
    end

    test "adds success flash message" do
      cr = CR.new() |> CR.add_flash(:success, "Success!")
      assert [%{severity: :success, message: "Success!"}] = cr.flash_messages
    end

    test "ignores invalid severity" do
      log =
        capture_log(fn ->
          cr = CR.new() |> CR.add_flash(:invalid, "Message")
          assert cr.flash_messages == []
        end)

      assert log =~ "Invalid flash message severity: :invalid"
    end

    test "accumulates multiple flash messages" do
      cr =
        CR.new()
        |> CR.add_flash(:info, "First")
        |> CR.add_flash(:success, "Second")

      assert length(cr.flash_messages) == 2
    end
  end

  describe "add_error/2" do
    test "adds string error" do
      cr = CR.new() |> CR.add_error("Something went wrong")
      assert ["Something went wrong"] = cr.errors
    end

    test "accumulates multiple errors" do
      cr =
        CR.new()
        |> CR.add_error("First error")
        |> CR.add_error("Second error")

      assert length(cr.errors) == 2
    end
  end

  describe "add_error/3" do
    test "adds error with form target" do
      cr = CR.new() |> CR.add_error(:email, "is invalid")
      assert [%{form_target: :email, msg: "is invalid"}] = cr.errors
    end
  end

  describe "wrap/1" do
    test "wraps in map with :composed_response key" do
      cr = CR.new()
      assert %{composed_response: ^cr} = CR.wrap(cr)
    end
  end

  describe "to_map/1" do
    test "converts to plain map" do
      cr =
        CR.new()
        |> CR.set_data(%{id: 1})
        |> CR.set_redirect("/home")
        |> CR.add_flash(:success, "Done")
        |> CR.add_error("Oops")

      result = CR.to_map(cr)

      assert result.data == %{id: 1}
      assert result.redirect_location == "/home"
      assert [%{severity: :success, message: "Done"}] = result.flash_messages
      assert ["Oops"] = result.errors
    end

    test "preserves order of flash messages and errors" do
      cr =
        CR.new()
        |> CR.add_flash(:info, "First")
        |> CR.add_flash(:success, "Second")
        |> CR.add_error("Error 1")
        |> CR.add_error("Error 2")

      result = CR.to_map(cr)

      assert [
               %{severity: :info, message: "First"},
               %{severity: :success, message: "Second"}
             ] = result.flash_messages

      assert ["Error 1", "Error 2"] = result.errors
    end
  end

  describe "unwrap_to_map/1" do
    test "extracts and converts wrapped response" do
      cr = CR.new() |> CR.set_data(%{id: 1})
      wrapped = CR.wrap(cr)

      result = CR.unwrap_to_map(wrapped)

      assert result.data == %{id: 1}
    end
  end

  describe "predicates" do
    test "has_errors?/1 returns false for empty errors" do
      refute CR.new() |> CR.has_errors?()
    end

    test "has_errors?/1 returns true when errors exist" do
      assert CR.new() |> CR.add_error("oops") |> CR.has_errors?()
    end

    test "has_flash?/1 returns false for empty flash" do
      refute CR.new() |> CR.has_flash?()
    end

    test "has_flash?/1 returns true when flash exists" do
      assert CR.new() |> CR.add_flash(:info, "hi") |> CR.has_flash?()
    end

    test "has_redirect?/1 returns false when no redirect" do
      refute CR.new() |> CR.has_redirect?()
    end

    test "has_redirect?/1 returns true when redirect exists" do
      assert CR.new() |> CR.set_redirect("/") |> CR.has_redirect?()
    end
  end

  describe "full pipeline" do
    test "composes a complete response" do
      cr =
        CR.new()
        |> CR.set_data(%{user: %{name: "Bob", email: "bob@example.com"}})
        |> CR.add_flash(:info, "Welcome back!")
        |> CR.add_flash(:warning, "Your subscription expires soon")
        |> CR.set_redirect("/dashboard")

      assert cr.data.user.name == "Bob"
      assert length(cr.flash_messages) == 2
      assert cr.redirect_location == "/dashboard"
      assert CR.has_flash?(cr)
      assert CR.has_redirect?(cr)
      refute CR.has_errors?(cr)
    end
  end
end
