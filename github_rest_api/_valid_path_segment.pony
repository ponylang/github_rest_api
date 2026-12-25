use req = "request"
use ut = "uri/template"

primitive _ValidPathSegment
  fun check(label: String, value: String): (None | req.InvalidURL) =>
    if (value == "") or (value == ".") or (value == "..") then
      req.InvalidURL(label + " cannot be empty, \".\", or \"..\"")
    end

primitive _ExpandTemplateSegment
  fun apply(
    template_url: String,
    var_name: String,
    label: String,
    value: String,
    missing_var_message: String)
    : (String | req.InvalidURL)
  =>
    match _ValidPathSegment.check(label, value)
    | let e: req.InvalidURL => return e
    end
    match \exhaustive\ ut.URITemplateParse(template_url)
    | let tpl: ut.URITemplate =>
      let vars = ut.URITemplateVariables .> set(var_name, value)
      let expanded: String val = tpl.expand(vars)
      let unexpanded: String val = tpl.expand(ut.URITemplateVariables)
      if _strip_fragment(expanded) == _strip_fragment(unexpanded) then
        return req.InvalidURL(missing_var_message)
      end
      expanded
    | let e: ut.URITemplateParseError => req.InvalidURL(e.message)
    end

  fun _strip_fragment(url: String): String =>
    try
      let hash = url.find("#")?
      url.substring(0, hash)
    else
      url
    end
