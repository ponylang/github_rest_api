use "json"
use req = "request"

class val GitPerson
  """
  A Git author, committer or tagger identity with a name and email address.
  """
  let name: String
  let email: String

  new val create(name': String, email': String) =>
    name = name'
    email = email'

primitive GitPersonJSONConverter is req.JSONConverter[GitPerson]
  """
  Converts a JSON object into a GitPerson.
  """
  fun apply(json: JSONNav, creds: req.Credentials): GitPerson ? =>
    let name = json("name").as_string()?
    let email = json("email").as_string()?

    GitPerson(name, email)
