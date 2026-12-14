defmodule Vibeflow.Accounts.NeonAuth do
  @moduledoc """
  Verifies a Neon Auth (Better Auth) JWT locally using Ed25519 (EdDSA),
  which OTP 25's :crypto supports. No external JWT library needed.
  """

  require Logger

  @jwks_url "https://ep-dawn-star-a4b5sxja.neonauth.us-east-1.aws.neon.tech/neondb/auth/.well-known/jwks.json"
  @issuer "https://ep-dawn-star-a4b5sxja.neonauth.us-east-1.aws.neon.tech"

  def verify_token(token) when is_binary(token) do
    with [h, p, s] <- String.split(token, "."),
         {:ok, header} <- b64_decode(h),
         {:ok, payload} <- b64_decode(p),
         {:ok, signature} <- b64_decode(s),
         {:ok, header_map} <- Jason.decode(header),
         {:ok, payload_map} <- Jason.decode(payload),
         :ok <- check_alg(header_map),
         {:ok, jwk} <- find_jwk(header_map["kid"]),
         true <- verify_signature(jwk, "#{h}.#{p}", signature),
         :ok <- check_claims(payload_map) do
      extract_user(payload_map)
    else
      {:error, reason} -> {:error, reason}
      false -> {:error, :bad_signature}
      other -> {:error, other}
    end
  end

  def verify_token(_), do: {:error, :missing_token}

  defp b64_decode(str) do
    # base64url -> base64
    padded =
      str
      |> String.replace("-", "+")
      |> String.replace("_", "/")
      |> pad()

    case Base.decode64(padded) do
      {:ok, bin} -> {:ok, bin}
      :error -> {:error, :bad_base64}
    end
  end

  defp pad(s) do
    case rem(byte_size(s), 4) do
      0 -> s
      2 -> s <> "=="
      3 -> s <> "="
      _ -> s
    end
  end

  defp check_alg(%{"alg" => "EdDSA"}), do: :ok
  defp check_alg(_), do: {:error, :unsupported_alg}

  # Cache JWKS in persistent_term for 5 minutes.
  defp find_jwk(kid) do
    keys = cached_keys()
    case Enum.find(keys, fn k -> k["kid"] == kid end) do
      nil -> {:error, :unknown_kid}
      k -> {:ok, k}
    end
  end

  defp cached_keys do
    case :persistent_term.get({__MODULE__, :keys}, nil) do
      {ts, keys} when is_integer(ts) ->
        if System.system_time(:second) - ts < 300 do
          keys
        else
          refresh_keys()
        end

      _ ->
        refresh_keys()
    end
  end

  defp refresh_keys do
    url = System.get_env("NEON_JWKS_URL") || @jwks_url

    case Req.get(url, receive_timeout: 15_000) do
      {:ok, %{status: 200, body: %{"keys" => keys}}} ->
        :persistent_term.put({__MODULE__, :keys}, {System.system_time(:second), keys})
        keys

      _ ->
        []
    end
  end

  defp verify_signature(%{"kty" => "OKP", "crv" => "Ed25519", "x" => x}, msg, signature) do
    case Base.url_decode64(x, padding: false) do
      {:ok, pub} when byte_size(pub) == 32 ->
        :crypto.verify(:eddsa, :none, msg, signature, [pub, :ed25519])

      _ ->
        false
    end
  end

  defp verify_signature(_, _, _), do: false

  defp check_claims(payload) do
    now = System.system_time(:second)

    cond do
      is_integer(payload["exp"]) and payload["exp"] < now ->
        {:error, :expired}

      is_binary(payload["iss"]) and not String.starts_with?(payload["iss"], @issuer) ->
        {:error, :bad_issuer}

      true ->
        :ok
    end
  end

  defp extract_user(payload) do
    email = payload["email"]

    if is_binary(email) and email != "" do
      {:ok,
       %{
         email: String.downcase(email),
         name: payload["name"] || payload["given_name"] || email,
         image: payload["picture"] || payload["image"]
       }}
    else
      {:error, :no_email}
    end
  end
end
