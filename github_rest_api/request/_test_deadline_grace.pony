use "time"

trait \nodoc\ tag _TestDeadlineGrace
  be _grace_over()

class \nodoc\ iso _TestGraceNotify is TimerNotify
  let _target: _TestDeadlineGrace

  new iso create(target: _TestDeadlineGrace) =>
    _target = target

  fun ref apply(timer: Timer, count: U64): Bool =>
    _target._grace_over()
    false
