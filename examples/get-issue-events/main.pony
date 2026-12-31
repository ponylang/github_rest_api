use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    try
      let size = MakePerPage(5) as PerPage
      GetIssueEvents("ponylang", "github_rest_api", 363, creds, size)
        .next[None](PrintLabels~apply(env))
    else
      env.err.print("Invalid page size.")
      env.exitcode(1)
    end

primitive PrintLabels
  """
  Print who added or removed each label and when.
  """
  fun apply(env: Env, result: (PaginatedList[IssueEvent] | RequestError)) =>
    match \exhaustive\ result
    | let page: PaginatedList[IssueEvent] =>
      for item in page.results.values() do
        match item.label
        | let label: IssueEventLabel
          if (item.event == "labeled") or (item.event == "unlabeled")
        =>
          env.out.print(
            item.created_at + " " + item.user.login + " " + item.event +
            " " + label.name)
        end
      end
      match page.next_page()
      | let p: Promise[(PaginatedList[IssueEvent] | RequestError)] =>
        p.next[None](PrintLabels~apply(env))
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
