defmodule VibeflowWeb.Api.V1.MediaController do
  use VibeflowWeb, :controller

  alias Vibeflow.Infrastructure.UploadCloudinary

  def upload(conn, params) do
    content_type =
      params["content_type"] || List.first(get_req_header(conn, "content-type")) || "image/jpeg"

    ext = extension_for(content_type)
    upload_id = params["upload_id"] || Ecto.UUID.generate()
    filename = "#{upload_id}#{ext}"
    temp_path = Path.join(System.tmp_dir!(), filename)

    {:ok, binary, conn} =
      Plug.Conn.read_body(conn, length: 100_000_000, read_length: 1_000_000)

    case File.write(temp_path, binary) do
      {:error, write_reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Upload failed", reason: inspect(write_reason)})

      :ok ->
        resource_type = resource_type_for(content_type)

        # Save locally so frontend can access media through the backend
        case save_local(temp_path, binary, content_type) do
          {:ok, local_path} ->
            # Upload to R2 as backup (don't block response on it)
            case UploadCloudinary.upload_file(temp_path, upload_kind_for(content_type), filename: filename, content_type: content_type) do
              {:ok, _} -> :ok
              {:error, _r2_reason} -> :ok
            end
            File.rm(temp_path)
            absolute_url = build_absolute_url(conn, local_path)
            json(conn, %{data: %{url: absolute_url, resource_type: resource_type}})

          {:error, _save_reason} ->
            # Local save failed, fall back to R2
            case UploadCloudinary.upload_file(temp_path, upload_kind_for(content_type), filename: filename, content_type: content_type) do
              {:ok, media} ->
                File.rm(temp_path)
                json(conn, %{data: %{url: media.url, resource_type: media.resource_type}})

              {:error, _r2_reason} ->
                File.rm(temp_path)
                conn
                |> put_status(:unprocessable_entity)
                |> json(%{error: "Upload failed"})
            end
        end
    end
  end

  defp build_absolute_url(conn, path) do
    scheme = to_string(conn.scheme)
    host = conn.host
    port = conn.port
    default_port = if scheme == "https", do: 443, else: 80
    port_str = if port != default_port, do: ":#{port}", else: ""
    "#{scheme}://#{host}#{port_str}#{path}"
  end

  defp save_local(temp_path, binary, _content_type) do
    uploads_dir = Path.join([:code.priv_dir(:vibeflow), "static", "uploads"])
    unless File.regular?(uploads_dir) do
      File.mkdir_p(uploads_dir)
    end

    dest_path = Path.join(uploads_dir, Path.basename(temp_path))

    case File.write(dest_path, binary) do
      :ok ->
        {:ok, "/uploads/#{Path.basename(dest_path)}"}
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp resource_type_for(content_type) do
    cond do
      String.starts_with?(content_type, "image/") -> "image"
      String.starts_with?(content_type, "video/") -> "video"
      String.starts_with?(content_type, "audio/") -> "audio"
      true -> "image"
    end
  end

  defp extension_for(content_type) do
    content_type
    |> String.split(";", parts: 2)
    |> hd()
    |> String.trim()
    |> case do
        "image/jpeg" -> ".jpg"
        "image/png" -> ".png"
        "image/gif" -> ".gif"
        "image/webp" -> ".webp"
        "video/mp4" -> ".mp4"
        "video/quicktime" -> ".mov"
        "video/webm" -> ".webm"
        "video/x-matroska" -> ".mkv"
        "audio/mpeg" -> ".mp3"
        "audio/mp3" -> ".mp3"
        "audio/mp4" -> ".m4a"
        "audio/aac" -> ".aac"
        "audio/wav" -> ".wav"
        "audio/ogg" -> ".ogg"
        "audio/opus" -> ".opus"
        "audio/flac" -> ".flac"
        "audio/webm" -> ".webm"
        _ -> ".bin"
      end
  end

  defp upload_kind_for(content_type) do
    cond do
      String.starts_with?(content_type, "image/") -> :image
      String.starts_with?(content_type, "video/") -> :video
      String.starts_with?(content_type, "audio/") -> :audio
      true -> :auto
    end
  end
end
