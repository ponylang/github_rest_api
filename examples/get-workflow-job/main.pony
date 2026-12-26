use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"

actor Main
  new create(env: Env) =>
    let id =
      try
        if env.args.size() != 2 then error end
        let n = env.args(1)?.i64()?
        if (n <= 0) or (n.string() != env.args(1)?) then error end
        n
      else
        env.err.print("Usage: get-workflow-job JOB_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GetWorkflowJob("ponylang", "github_rest_api", id, creds)
      .next[None](PrintResult~apply(env))

primitive PrintResult
  """
  Prints the job result and each step that GitHub reports.
  """
  fun apply(env: Env, result: WorkflowJobOrError) =>
    match \exhaustive\ result
    | let job: WorkflowJob =>
      let outcome = try job.conclusion as String else "no conclusion" end
      env.out.print(
        job.id.string() + " " + job.name + " " + job.status + " " + outcome)
      match \exhaustive\ job.steps
      | let steps: Array[WorkflowStep] val =>
        for step in steps.values() do
          let value = try step.conclusion as String else "no conclusion" end
          env.out.print(
            step.number.string() + " " + step.name + " " + step.status + " " +
              value)
        end
      | None => env.out.print("Step data unavailable")
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
