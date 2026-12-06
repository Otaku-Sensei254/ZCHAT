defmodule VibeflowWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :vibeflow

  # The session will be stored in the cookie and signed,
  # this means its contents can be read but not tampered with.
  # Set :encryption_salt if you would also like to encrypt it.
  @session_options [
    store: :cookie,
    key: "_vibeflow_key",
    signing_salt: "3HaKtH91",
    same_site: "Lax"
  ]
  socket "/socket", VibeflowWeb.UserSocket,
    websocket: [check_origin: false],
    longpoll: false

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [
      # delay for at least 5mins
      idle_timeout: 300_000,
      connect_info: [session: @session_options]
    ]

  # Serve at "/" the static files from "priv/static" directory.
  #
  # You should set gzip to true if you are running phx.digest
  # when deploying your static files in production.
  plug Plug.Static,
    at: "/",
    from: :vibeflow,
    gzip: false,
    only: ~w(
      assets
      fonts
      images
      uploads
      favicon.ico
      favicon-16x16.png
      favicon-32x32.png
      apple-touch-icon.png
      site.webmanifest
      browserconfig.xml
      robots.txt
    )

  # Code reloading can be explicitly enabled under the
  # :code_reloader configuration of your endpoint.
  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
    plug Phoenix.Ecto.CheckRepoStatus, otp_app: :vibeflow
  end

  plug Phoenix.LiveDashboard.RequestLogger,
    param_key: "request_logger",
    cookie_key: "request_logger"

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options

  # Set x-socket-csrf-token header so the React frontend can extract it
  # and use it for Phoenix WebSocket CSRF authentication.
  plug :put_socket_csrf_token

  plug CORSPlug, origin: [
    "https://vibeflow.gigalixirapp.com",
    "http://localhost:3000",
    ~r"^https://[\w-]+\.vercel\.app$"
  ],
    methods: ["GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS", "HEAD"],
    headers: ["content-type", "authorization", "accept", "x-requested-with"],
    expose: ["*"],
    credentials: true,
    max_age: 86400

  # Serve uploaded files from priv/static/uploads
  plug Plug.Static,
    at: "/uploads",
    from: "priv/static/uploads",
    gzip: false

  # plug Plug.Static,
  # at: "/uploads",
  # from: Path.expand("./priv/static/uploads"),
  # gzip: false

  plug VibeflowWeb.Router

  defp put_socket_csrf_token(conn, _opts) do
    csrf_token = Plug.CSRFProtection.get_csrf_token()
    put_resp_header(conn, "x-socket-csrf-token", csrf_token)
  end
end
