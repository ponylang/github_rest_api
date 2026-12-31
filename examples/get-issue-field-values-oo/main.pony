use "../../github_rest_api"
use "../../github_rest_api/request"
use "net"
use "promises"

actor Main
  new create(env: Env) =>
    let creds = Credentials(TCPConnectAuth(env.root))
    try
      let size = MakePerPage(1) as PerPage
      GetIssue("ponylang", "ponyc", 7755, creds)
        .next[None]({(result: IssueOrError) =>
          match \exhaustive\ result
          | let issue: Issue =>
            issue.get_field_values(size).next[None](PrintFields~apply(env))
          | let e: RequestError =>
            env.err.print(e.message())
            env.exitcode(1)
          end
        })
    else
      env.err.print("Invalid page size.")
      env.exitcode(1)
    end

primitive PrintFields
  """
  Print each single-select option with its field name or field ID.
  """
  fun apply(
    env: Env,
    result: (PaginatedList[IssueFieldValue] | RequestError))
  =>
    match \exhaustive\ result
    | let page: PaginatedList[IssueFieldValue] =>
      for field in page.results.values() do
        match field.single_select_option
        | let option: IssueFieldOption =>
          let name =
            match field.issue_field_name
            | let label: String => label
            else field.issue_field_id.string()
            end
          env.out.print(name + " = " + option.name)
        end
      end
      match page.next_page()
      | let p: Promise[(PaginatedList[IssueFieldValue] | RequestError)] =>
        p.next[None](PrintFields~apply(env))
      end
    | let e: RequestError =>
      env.err.print(e.message())
      env.exitcode(1)
    end
