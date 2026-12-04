use "net"

primitive _ConnectionFailureMessage
  """
  The message a request reports when its connection fails for `reason`.
  """
  fun apply(reason: ConnectionFailureReason): String =>
    match \exhaustive\ reason
    | ConnectionFailedDNS => "DNS resolution failed"
    | ConnectionFailedTCP => "Unable to connect"
    | ConnectionFailedSSL => "SSL handshake failed"
    | ConnectionFailedTimeout => "Connection timed out"
    | ConnectionFailedTimerError => "Connect timer failed"
    end
