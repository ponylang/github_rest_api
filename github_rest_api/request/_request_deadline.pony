use "time"

primitive _RequestDeadline
  """
  The time a request has from the moment it starts: 60 seconds. The time
  spent on the DNS lookup, the TCP connect, the TLS handshake, every redirect
  hop, and the response all counts. When it runs out, the request fails with
  `RequestTimedOut`.
  """
  fun nanos(): U64 =>
    60_000_000_000

  fun from_now(): U64 =>
    """
    The deadline for a request that starts now, on the monotonic clock that
    `Time.nanos()` reads.
    """
    Time.nanos() + nanos()

  fun remaining(deadline: U64, now: U64): (U64 | None) =>
    """
    The nanoseconds left before `deadline` at `now`, or `None` when the
    deadline has passed.
    """
    if now < deadline then deadline - now else None end

primitive _ClosedFailure
  """
  The failure for a connection that closed before the request completed.
  Once the deadline has passed it is `RequestTimedOut`, because the idle
  timeout can close the connection just after the deadline passed and before
  the deadline's timer message arrives. Otherwise it is
  `ConnectionClosedEarly` when the request was sent and `RequestNotSent`
  when it was not.
  """
  fun apply(deadline: U64, now: U64, sent: Bool)
    : (RequestTimedOut | ConnectionClosedEarly | RequestNotSent)
  =>
    if _RequestDeadline.remaining(deadline, now) is None then
      RequestTimedOut
    elseif sent then
      ConnectionClosedEarly
    else
      RequestNotSent
    end
