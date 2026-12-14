defmodule VibeflowWeb.Api.V1.PostMusic do
  @moduledoc """
  Resolves and serializes the music track accompanying a post/current.

  New posts/currents store `music_track_id` (FK, like waves). Older currents
  stored the track as an `audio` entry with `music_track_id` inside
  `media_files`; those are resolved here too so they play identically.
  """

  alias Vibeflow.Music.MusicTrack
  alias Vibeflow.Repo

  def music_track_json(post) do
    case resolve_music_track(post) do
      nil -> nil
      track -> track_json(track)
    end
  end

  def track_json(track) do
    %{
      id: track.id,
      title: track.title,
      artist: track.artist,
      audio_url: track.audio_url,
      cover_art: track.cover_art
    }
  end

  def resolve_music_track(post) do
    case Map.get(post, :music_track) do
      %MusicTrack{} = track -> track
      _ -> lookup(music_track_id(post))
    end
  end

  defp music_track_id(post) do
    Map.get(post, :music_track_id) || legacy_media_music_id(post)
  end

  defp legacy_media_music_id(post) do
    files = Map.get(post, :media_files) || []

    Enum.find_value(files, fn f ->
      if (f["type"] || f[:type]) == "audio", do: f["music_track_id"] || f[:music_track_id]
    end)
  end

  defp lookup(nil), do: nil
  defp lookup(id) when is_integer(id), do: Repo.get(MusicTrack, id)

  defp lookup(id) when is_binary(id) do
    case Integer.parse(id) do
      {n, _} -> Repo.get(MusicTrack, n)
      :error -> nil
    end
  end

  defp lookup(_), do: nil
end
