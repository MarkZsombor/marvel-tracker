defmodule Backend.Games.GameTest do
  use Backend.DataCase, async: true

  alias Backend.Games.Game

  @valid %{hero: "Spider-Man", scenario: "Rhino"}
  @free_text [:hero2, :aspect, :aspect2, :difficulty, :notes, :modular_sets]

  test "aspect2 without hero2 is rejected" do
    cs = Game.changeset(%Game{}, Map.put(@valid, :aspect2, "Leader"))

    assert errors_on(cs).aspect2 == ["requires a second hero"]
  end

  test "aspect2 with hero2 is valid" do
    cs = Game.changeset(%Game{}, Map.merge(@valid, %{hero2: "Ms. Marvel", aspect2: "Leader"}))

    assert cs.valid?
  end

  test "whitespace-only hero2 counts as unset" do
    cs = Game.changeset(%Game{}, Map.merge(@valid, %{hero2: "   ", aspect2: "Leader"}))

    assert errors_on(cs).aspect2 == ["requires a second hero"]
  end

  test "aspect is trimmed" do
    cs = Game.changeset(%Game{}, Map.put(@valid, :aspect, "  Leader  "))

    assert Ecto.Changeset.get_change(cs, :aspect) == "Leader"
  end

  test "whitespace-only notes are stored as nil" do
    cs = Game.changeset(%Game{}, Map.put(@valid, :notes, "   "))

    assert Ecto.Changeset.get_field(cs, :notes) == nil
  end

  for field <- [:hero, :scenario | @free_text] do
    test "#{field} accepts 255 characters and rejects 256" do
      field = unquote(field)
      base = Map.put(@valid, :hero2, "Ms. Marvel")
      ok = Game.changeset(%Game{}, Map.put(base, field, String.duplicate("a", 255)))
      too_long = Game.changeset(%Game{}, Map.put(base, field, String.duplicate("a", 256)))

      refute Map.has_key?(errors_on(ok), field)
      assert errors_on(too_long)[field] != nil
    end
  end

  test "won is nil when not given" do
    cs = Game.changeset(%Game{}, @valid)

    assert Ecto.Changeset.get_field(cs, :won) == nil
  end

  test "won true and false are stored as given" do
    assert Ecto.Changeset.get_field(Game.changeset(%Game{}, Map.put(@valid, :won, true)), :won) ==
             true

    assert Ecto.Changeset.get_field(Game.changeset(%Game{}, Map.put(@valid, :won, false)), :won) ==
             false
  end

  test "hero is not trimmed" do
    cs = Game.changeset(%Game{}, %{@valid | hero: "  Spider-Man  "})

    assert Ecto.Changeset.get_change(cs, :hero) == "  Spider-Man  "
  end
end
