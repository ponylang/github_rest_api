use "time"

trait tag _DeadlineTarget
  """
  A requester that fails its request when the request deadline passes.
  """
  be _deadline_reached()

class iso _DeadlineNotify is TimerNotify
  """
  Tells the requester that its deadline has passed.
  """
  let _target: _DeadlineTarget

  new iso create(target: _DeadlineTarget) =>
    _target = target

  fun ref apply(timer: Timer, count: U64): Bool =>
    _target._deadline_reached()
    false
