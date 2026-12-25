use req = "request"

primitive _ValidPathSegment
  fun check(label: String, value: String): (None | req.InvalidURL) =>
    if (value == "") or (value == ".") or (value == "..") then
      req.InvalidURL(label + " cannot be empty, \".\", or \"..\"")
    end
