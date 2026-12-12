defmodule Backend.Repo.Migrations.CreateGames do
  use Ecto.Migration

  def change do
    create table(:games) do
      add :hero, :string, null: false
      add :scenario, :string, null: false
      add :won, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end
  end
end
