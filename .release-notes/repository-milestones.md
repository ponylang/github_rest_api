## Manage repository milestones

You can now list, fetch, create, update, and delete repository milestones, and list the labels for issues in a milestone. A new `Milestone` model exposes each milestone's metadata, issue counts, URLs, and optional `description`, `closed_at`, and `due_on` fields. `MilestoneJSONConverter` parses milestone JSON into a `Milestone`.

Use `GetRepositoryMilestones` or `Repository.get_milestones()` to list milestones. You can filter and order results with `MilestoneState`, `MilestoneSort` (`SortByDueOn` or `SortByCompleteness`), `SortDirection`, and `PerPage`. Use `GetMilestone` or `Repository.get_milestone()` to fetch a single milestone by number.

```pony
GetRepositoryMilestones("ponylang", "ponyc", creds where state = StateAll)
repo.get_milestones(where state = StateAll)

GetMilestone("ponylang", "ponyc", 1, creds)
repo.get_milestone(1)
```

Use `CreateMilestone` or `Repository.create_milestone()` to create a milestone. Use `UpdateMilestone` or `Milestone.update()` to edit its title, state, description, or due date. Use `DeleteMilestone` or `Milestone.delete()` to delete a milestone. Use `GetMilestoneLabels` or `Milestone.get_labels()` to list labels on its issues.

```pony
CreateMilestone(owner, repo_name, "v1.0", creds)
repo.create_milestone("v1.0")

UpdateMilestone(owner, repo_name, 1, creds where title = "v1.1")
milestone.update(where new_title = "v1.1")

DeleteMilestone(owner, repo_name, 1, creds)
milestone.delete()

GetMilestoneLabels("ponylang", "ponyc", 1, creds)
milestone.get_labels()
```
