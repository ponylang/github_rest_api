use "time"

trait \nodoc\ tag _TestGraceTarget
  be _grace_over()

class \nodoc\ _TestGraceNotify is TimerNotify
  let _target: _TestGraceTarget

  new iso create(target: _TestGraceTarget) =>
    _target = target

  fun ref apply(timer: Timer, count: U64): Bool =>
    _target._grace_over()
    false
