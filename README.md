Game tracker for Marvel Champions

Stack: React + TypeScript (Vite) frontend, Phoenix/Elixir backend with Absinthe GraphQL, PostgreSQL.

## Layout

- `backend/`: Phoenix API. GraphQL endpoint at `/api/graphql`, schema in `lib/backend_web/schema.ex`.
- `frontend/`: React app. Vite proxies `/api` to the Phoenix server on port 4000.

## Running

Requires Postgres on localhost:5432 (user `postgres`, password `postgres`, see `backend/config/dev.exs`).

```sh
cd backend
mix deps.get
mix ecto.setup       # create database, run migrations, seed
mix phx.server       # http://localhost:4000

cd frontend
npm install
npm run dev          # http://localhost:5173
```

Tests: `cd backend && mix test`
