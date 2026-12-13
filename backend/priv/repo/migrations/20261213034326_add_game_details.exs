defmodule Backend.Repo.Migrations.AddGameDetails do
  use Ecto.Migration

  def up do
    alter table(:games) do
      add :hero2, :string
      add :aspect, :string
      add :aspect2, :string
      add :difficulty, :string
      add :notes, :string
      add :modular_sets, :string
      modify :won, :boolean, null: true, default: nil
    end
  end
end
