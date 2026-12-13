# Search View Plan — Backend Specification (ZCHAT) & Frontend Alignment (VibeFlow)

## Goal
Support a dedicated `/search` view in VibeFlow where:
- The default view (empty query `q`) fetches **all** published **Posts** and **Currents** (`All | Posts | Currents | Users`).
- Typing a query searches across Posts, Currents, tags, categories, and usernames.
- The `Feed` search bar redirects users to `/search`.
- The bottom `PillNav` has `Search` centered (3rd item) and `Chat` in the 4th slot, with unread `notificationCount` displayed on the mobile hamburger icon.

---

## Backend Tasks for Kilo (`ZCHAT` — Phoenix / Elixir)

### 1. Move `/feed/posts/search` into `OptionalApiAuth` Scope
**File**: `ZCHAT/lib/vibeflow_web/router.ex` (lines 41–57)

Currently `get "/feed/posts/search", FeedController, :search_posts` is under `pipe_through :api` (no user assignment), so `conn.assigns[:current_user]` is always `nil`. Move it into the `pipe_through [:api, VibeflowWeb.Plugs.OptionalApiAuth]` scope (alongside `/users/search` and `/currents`):
```elixir
  scope "/api/v1", VibeflowWeb.Api.V1 do
    pipe_through [:api, VibeflowWeb.Plugs.OptionalApiAuth]

    get "/posts/:uuid", PostController, :show
    get "/feed/posts/search", FeedController, :search_posts
    get "/feed/suggestions", FeedController, :suggestions
    get "/users/search", UserController, :search
    ...
```

---

### 2. Include `content_type` in `FeedController.post_json/1`
**File**: `ZCHAT/lib/vibeflow_web/controllers/api/v1/feed_controller.ex` (lines 142–161)

Add `content_type: post.content_type || "standard"` to `post_json/1` so the frontend can distinguish standard posts (`"standard"`) from Currents (`"current"`):
```elixir
  defp post_json(post) do
    %{
      id: post.id,
      uuid: post.uuid,
      title: post.title,
      content: post.content,
      content_type: post.content_type || "standard",
      media_files: clean_media_files(post.media_files),
      tags: post.tags || [],
      category: post.category,
      view_count: post.view_count,
      reposts_count: post.reposts_count,
      saves_count: post.saves_count || 0,
      likes_count: Map.get(post, :likes_count, 0),
      comments_count: Map.get(post, :comments_count, 0),
      is_featured: Map.get(post, :is_featured, false),
      user: user_json(post.user),
      inserted_at: post.inserted_at,
      updated_at: post.updated_at
    }
  end
```

---

### 3. Upgrade `Vibeflow.Posts.search_posts/2`
**File**: `ZCHAT/lib/posts.ex` (around line 337)

Currently `search_posts(query)` hardcodes `limit: 5`, only matches `title` and `content`, and does not load counts/associations for `enrich_posts/2`.

Replace/update it to `search_posts(query \\ "", opts \\ [])`:
- Filter `p.status == "published"`.
- Filter `p.content_type` when `opts[:type]` is `"standard"` or `"current"`; include both when `"all"` / `nil` / `""`.
- Filter by `opts[:category]` when non-empty (using `filter_by_category/2`).
- When `query` (trimmed) is **empty**, return **all** matching published posts & currents ordered by `[desc: p.inserted_at]`.
- When `query` is **non-empty**, match case-insensitively (`ilike`) across `p.title`, `p.content`, `u.username`, `p.category`, and `p.tags` (`fragment("array_to_string(?, ',') ILIKE ?", p.tags, ^pattern)`).
- Compute `likes_count` and `comments_count`, paginate with `page` (default `1`) and `per_page` (default `20`, max `50`), and preload `[:user, :likes, :reposts, comments: :user]`.

```elixir
  def search_posts(query \\ "", opts \\ []) do
    page = max(opts[:page] || 1, 1)
    per_page = opts[:per_page] |> Kernel.||(20) |> min(50) |> max(1)
    type = opts[:type]
    category = opts[:category]
    trimmed = query |> to_string() |> String.trim()

    base =
      from(p in Post,
        where: p.status == "published",
        join: u in assoc(p, :user),
        left_join: l in assoc(p, :likes),
        left_join: c in assoc(p, :comments),
        group_by: [p.id, u.id],
        order_by: [desc: p.inserted_at],
        limit: ^per_page,
        offset: ^((page - 1) * per_page),
        select_merge: %{
          likes_count: count(l.id, :distinct),
          comments_count: count(c.id, :distinct)
        }
      )

    base =
      case type do
        t when t in ["standard", "current"] ->
          from([p, u] in base, where: p.content_type == ^t)
        _ ->
          base
      end

    base = filter_by_category(base, category)

    base =
      if trimmed != "" do
        pattern = "%#{trimmed}%"
        from([p, u] in base,
          where:
            ilike(p.title, ^pattern) or
              ilike(p.content, ^pattern) or
              ilike(u.username, ^pattern) or
              ilike(p.category, ^pattern) or
              fragment("array_to_string(?, ',') ILIKE ?", p.tags, ^pattern)
        )
      else
        base
      end

    base
    |> Repo.all()
    |> Repo.preload([:user, :likes, :reposts, comments: :user])
  end
```

---

### 4. Update `FeedController.search_posts/2`
**File**: `ZCHAT/lib/vibeflow_web/controllers/api/v1/feed_controller.ex` (lines 43–50)

Accept `q` (optional, default `""`), `page`, `per_page`, `type` (`"all"` | `"standard"` | `"current"`), and `category`, and enrich via `enrich_posts/2`:
```elixir
  def search_posts(conn, params) do
    query = params["q"] || ""
    page = parse_int(params["page"], 1)
    per_page = parse_int(params["per_page"], 20)
    type = params["type"] || "all"
    category = params["category"]

    posts =
      Vibeflow.Posts.search_posts(query,
        page: page,
        per_page: per_page,
        type: type,
        category: category
      )

    current_user = conn.assigns[:current_user]

    json(conn, %{
      data: %{
        posts: enrich_posts(posts, current_user),
        page: page,
        has_more: length(posts) == per_page
      }
    })
  end

  defp parse_int(nil, default), do: default
  defp parse_int(val, default) when is_binary(val) do
    case Integer.parse(val) do
      {n, _} when n > 0 -> n
      _ -> default
    end
  end
  defp parse_int(_, default), do: default
```

---

### 5. Optional: `UserController.search/2` Empty Query Support
**File**: `ZCHAT/lib/vibeflow_web/controllers/api/v1/user_controller.ex` (lines 45–49)

Optionally handle `params` without `"q"` or with empty `"q"` (returning up to 20 recent users or `[]`). Currently `Vibeflow.Accounts.search_users(query, exclude_id)` runs on `%{"q" => query}`.

---

## API Contract Expected by Frontend (`VibeFlow`)

- `GET /api/v1/feed/posts/search?q=&type=all&category=&page=1&per_page=20`
  - Returns `{ data: { posts: [...], page: 1, has_more: boolean } }`
  - Each post includes `content_type` (`"standard"` or `"current"`), `likes_count`, `comments_count`, `reposts_count`, `saves_count`, `is_liked`, `is_reposted`, `is_saved`, `is_following`, `tags`, `category`, `media_files`, and `user`.
- `GET /api/v1/users/search?q=...`
  - Returns `{ data: { users: [...] } }`.

## Verification (Backend)
```bash
cd /home/dennis/Projects/DHuhuTechLabs/VF/ZCHAT
mix test
```
