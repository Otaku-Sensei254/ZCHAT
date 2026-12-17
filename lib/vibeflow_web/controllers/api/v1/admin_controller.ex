defmodule VibeflowWeb.Api.V1.AdminController do
  use VibeflowWeb, :controller

  import Ecto.Query

  alias Vibeflow.Accounts
  alias Vibeflow.Posts
  alias Vibeflow.Repo
  alias Vibeflow.SiteSettings

  def stats(conn, _params) do
    stats = Posts.get_system_stats()
    categories = Posts.count_posts_by_category()
    tags = Posts.count_top_tags()

    json(conn, %{
      data: %{
        stats: %{
          total_users: stats.total_users,
          total_posts: stats.total_posts,
          total_comments: stats.total_comments
        },
        categories: Enum.map(categories, fn {cat, count} -> %{category: cat, count: count} end),
        tags: Enum.map(tags, fn {tag, count} -> %{tag: tag, count: count} end)
      }
    })
  end

  def theme(conn, _params) do
    enabled = SiteSettings.halloween_enabled?()
    json(conn, %{data: %{halloween_enabled: enabled}})
  end

  def halloween_theme(conn, %{"enabled" => enabled}) do
    unless Vibeflow.Accounts.user_has_role?(conn.assigns.current_user, "admin") do
      conn
      |> put_status(:forbidden)
      |> json(%{error: "Admin access required"})
    end

    SiteSettings.set_halloween_enabled(enabled)
    json(conn, %{data: %{halloween_enabled: enabled}})
  end

  def halloween_theme(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "enabled parameter is required"})
  end

  def stats_brief(conn, _params) do
    user_count = Repo.aggregate(Vibeflow.Accounts.User, :count)
    post_count = Repo.aggregate(Posts.Post, :count)
    today = Date.utc_today()
    online_now =
      from(u in Vibeflow.Accounts.User, where: u.last_ping_date == ^today, select: count(u.id))
      |> Repo.one()

    json(conn, %{data: %{user_count: user_count, post_count: post_count, online_now: online_now}})
  end

  def users(conn, params) do
    opts = []
    opts = if params["search"], do: Keyword.put(opts, :search, params["search"]), else: opts
    opts = if params["sort_by"], do: Keyword.put(opts, :sort_by, params["sort_by"]), else: opts

    users =
      Accounts.list_users(opts)
      |> Repo.preload(:roles)

    json(conn, %{
      data: %{
        users: Enum.map(users, &admin_user_json/1)
      }
    })
  end

  def update_user_roles(conn, %{"id" => id}) do
    user = Accounts.get_user!(String.to_integer(id))
    role_ids = (conn.params["role_ids"] || []) |> Enum.map(&String.to_integer/1)

    case Accounts.update_user_roles(user, role_ids) do
      {:ok, updated_user} ->
        updated_user = Repo.preload(updated_user, :roles)
        json(conn, %{data: %{user: admin_user_json(updated_user)}})

      {:error, _} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Could not update roles"})
    end
  end

  def remove_role(conn, %{"user_id" => user_id, "role_id" => role_id}) do
    case Accounts.remove_role_from_user(
           String.to_integer(user_id),
           String.to_integer(role_id)
         ) do
      {:ok, _} ->
        json(conn, %{data: %{success: true}})

      {:error, msg} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: msg})
    end
  end

  def toggle_role(conn, %{"user_id" => user_id, "role_id" => role_id}) do
    user = Accounts.get_user!(String.to_integer(user_id)) |> Repo.preload(:roles)
    target_role_id = String.to_integer(role_id)
    current_role_ids = Enum.map(user.roles, & &1.id)

    new_role_ids =
      if target_role_id in current_role_ids do
        List.delete(current_role_ids, target_role_id)
      else
        [target_role_id | current_role_ids]
      end

    case Accounts.update_user_roles(user, new_role_ids) do
      {:ok, updated_user} ->
        updated_user = Repo.preload(updated_user, :roles)
        json(conn, %{data: %{user: admin_user_json(updated_user)}})

      {:error, _} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Could not toggle role"})
    end
  end

  def verifications(conn, params) do
    filter = params["filter"] || "pending"

    requests =
      if filter == "pending" do
        Accounts.list_pending_verification_requests()
      else
        Accounts.list_verification_requests()
      end

    json(conn, %{
      data: %{
        requests: Enum.map(requests, &verification_json/1)
      }
    })
  end

  def approve_verification(conn, %{"id" => id}) do
    request = Accounts.get_verification_request!(String.to_integer(id))
    admin_id = conn.assigns.current_user.id

    case Accounts.approve_verification_request(request, admin_id) do
      {:ok, _} ->
        json(conn, %{data: %{success: true}})

      _ ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Could not approve"})
    end
  end

  def reject_verification(conn, %{"id" => id}) do
    request = Accounts.get_verification_request!(String.to_integer(id))
    admin_id = conn.assigns.current_user.id
    admin_notes = conn.params["admin_notes"]

    case Accounts.reject_verification_request(request, admin_id, admin_notes) do
      {:ok, _} ->
        json(conn, %{data: %{success: true}})

      _ ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Could not reject"})
    end
  end

  def broadcast_email(conn, params) do
    subject = params["subject"]
    body = params["body"]

    sender_name =
      case String.trim(to_string(params["sender_name"] || "")) do
        "" -> "VibeFlow Team"
        name -> name
      end

    if String.trim(subject || "") == "" or String.trim(body || "") == "" do
      conn
      |> put_status(:unprocessable_entity)
      |> json(%{error: "Subject and body are required"})
    else
      case Accounts.broadcast_email(subject, body, sender_name) do
        {:ok, sent_count, total_count} ->
          json(conn, %{data: %{sent: sent_count, total: total_count}})
        {:error, reason} ->
          conn
          |> put_status(:internal_server_error)
          |> json(%{error: "Failed to send emails", details: inspect(reason)})
      end
    end
  end

  def roles(conn, _params) do
    all_roles = Accounts.get_roles()

    json(conn, %{
      data: %{
        roles: Enum.map(all_roles, &role_json/1)
      }
    })
  end

  def create_role(conn, params) do
    permission_ids = params["permission_ids"] || []

    case Accounts.create_role(params, permission_ids) do
      {:ok, role} ->
        role = Repo.preload(role, :permissions)
        json(conn, %{data: %{role: role_json(role)}})

      {:error, _changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Could not create role"})
    end
  end

  def permissions(conn, _params) do
    all_permissions = Accounts.list_permissions()

    json(conn, %{
      data: %{
        permissions:
          Enum.map(all_permissions, fn p -> %{id: p.id, slug: p.slug, description: p.description} end)
      }
    })
  end

  def verification_count(conn, _params) do
    pending = Accounts.list_pending_verification_requests() |> length()
    json(conn, %{data: %{pending_count: pending}})
  end

  defp admin_user_json(user) do
    %{
      id: user.id,
      username: user.username,
      email: user.email,
      avatar_url: user.avatar_url,
      bio: user.bio,
      is_verified: user.is_verified,
      inserted_at: user.inserted_at,
      roles:
        Enum.map(user.roles || [], fn r -> %{id: r.id, name: r.name} end)
    }
  end

  defp verification_json(request) do
    %{
      id: request.id,
      status: request.status,
      social_links: request.social_links || [],
      admin_notes: request.admin_notes,
      user: %{
        id: request.user.id,
        username: request.user.username,
        avatar_url: request.user.avatar_url,
        is_verified: request.user.is_verified
      },
      inserted_at: request.inserted_at
    }
  end

  defp role_json(role) do
    %{
      id: role.id,
      name: role.name,
      permissions:
        Enum.map(role.permissions || [], fn p -> %{id: p.id, slug: p.slug, description: p.description} end)
    }
  end
end
