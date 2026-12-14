defmodule Vibeflow.Accounts.GoogleAuth do
  @moduledoc """
  Verifies a Google ID token via Google's tokeninfo endpoint (no extra
  deps, works on OTP 25).
  """

  require Logger

  @client_id "175951330735-25k2nh44r67hjrl2loc0bo8duj750vb8.apps.googleusercontent.com"

  def verify(credential) when is_binary(credential) do
    url = "https://oauth2.googleapis.com/tokeninfo?id_token=#{URI.encode_www_form(credential)}"

    case Req.get(url, receive_timeout: 15_000) do
      {:ok, %{status: 200, body: body}} when is_map(body) ->
        validate(body)

      {:ok, %{status: status, body: body}} ->
        Logger.warning("Google tokeninfo returned #{status}: #{inspect(body)}")
        {:error, :invalid_token}

      {:error, reason} ->
        Logger.error("Google tokeninfo request failed: #{inspect(reason)}")
        {:error, :request_failed}
    end
  end

  def verify(_), do: {:error, :missing_credential}

  defp validate(body) do
    aud = body["aud"]
    email = body["email"]
    email_verified = body["email_verified"]

    cond do
      aud != @client_id ->
        {:error, :bad_audience}

      not is_binary(email) or email == "" ->
        {:error, :no_email}

      email_verified not in [true, "true"] ->
        {:error, :email_not_verified}

      true ->
        {:ok,
         %{
           email: String.downcase(email),
           name: body["name"] || body["given_name"] || email,
           image: body["picture"]
         }}
    end
  end
end
