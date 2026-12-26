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
        env.err.print("Usage: get-workflow-run-jobs-oo RUN_ID")
        env.exitcode(1)
        return
      end
    let creds = Credentials(TCPConnectAuth(env.root))
    GetWorkflowRun("ponylang", "github_rest_api", id, creds)
      .next[None]({(result: WorkflowRunOrError) =>
        match \exhaustive\ result
        | let run: WorkflowRun =>
          run.get_jobs().next[None](PrintResult~apply(env))
        | let e: RequestError =>
          env.err.print(e.message())
          env.exitcode(1)
        end
      })

primitive PrintResult
  """
  Prints the job IDs, names, statuses and conclusions on the first page.
  """
  fun apply(env: Env, result: (PaginatedList[WorkflowJob] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[WorkflowJob] =>
      for job in page.results.values() do
        let outcome = try job.conclusion as String else "no conclusion" end
        env.out.print(
          job.id.string() + " " + job.name + " " + job.status + " " + outcome)
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
