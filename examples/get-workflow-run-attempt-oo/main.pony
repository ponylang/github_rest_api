use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    (let id, let attempt) =
      try
        if env.args.size() != 3 then error end
        (_positive(env.args(1)?)?, _positive(env.args(2)?)?)
      else
        env.err.print(
          "Usage: get-workflow-run-attempt-oo RUN_ID ATTEMPT_NUMBER")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GetWorkflowRun("ponylang", "github_rest_api", id, creds)
      .next[None]({(result: WorkflowRunOrError) =>
        match \exhaustive\ result
        | let run: WorkflowRun =>
          run.get_attempt(attempt).next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

  fun _positive(value: String): I64 ? =>
    let n = value.i64()?
    if (n <= 0) or (n.string() != value) then error end
    n

primitive PrintResult
  """
  Prints the run ID, attempt number, status and conclusion.
  """
  fun apply(env: Env, result: WorkflowRunAttemptOrError) =>
    match \exhaustive\ result
    | let run: WorkflowRunAttempt =>
      let number = run.run_attempt.string()
      let status = try run.status as String else "unknown" end
      let outcome = try run.conclusion as String else "no conclusion" end
      env.out.print(
        run.id.string() + " " + number + " " + status + " " + outcome)
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
