use ct = "constrained_types"
use "pony_test"

primitive \nodoc\ GitHubTokenTests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestGitHubTokenAccepts)
    test(_TestGitHubTokenRejects)
    test(_TestGitHubTokenAcceptsProperty)
    test(_TestGitHubTokenRejectsOutsideByteProperty)

primitive \nodoc\ _TokenChars
  fun apply(): Array[U8] val =>
    recover val
      let chars = Array[U8]
      chars.append("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
      chars.append("abcdefghijklmnopqrstuvwxyz")
      chars.append("0123456789-._~+/")
      chars
    end

primitive \nodoc\ _AssertTokenAccepted
  fun apply(h: TestHelper, value: String) =>
    match \exhaustive\ MakeGitHubToken(value)
    | let t: GitHubToken =>
      h.assert_eq[String](value, t())
    | let f: ct.ValidationFailure =>
      h.fail("Expected " + value + " to be accepted")
    end

primitive \nodoc\ _TokenRejection
  """
  Returns the single error message for a rejected `value`, or None if
  `value` is accepted or the failure does not have exactly one message.
  """
  fun apply(value: String): (String | None) =>
    match \exhaustive\ MakeGitHubToken(value)
    | let _: GitHubToken =>
      None
    | let f: ct.ValidationFailure =>
      let errors = f.errors()
      if errors.size() == 1 then
        try errors(0)? end
      end
    end

class \nodoc\ iso _TestGitHubTokenAccepts is UnitTest
  fun name(): String => "request/github-token/accepts"

  fun ref apply(h: TestHelper) =>
    for value in
      [ "ghp_abc123"; "github_pat_11ABC_xyz"; "a-b.c_d~e+f/g"; "abc=="; "a="
        "AZaz09" ].values()
    do
      _AssertTokenAccepted(h, value)
    end

class \nodoc\ iso _TestGitHubTokenRejects is UnitTest
  """
  Every rejected value gets the same single message, so the message does not
  repeat the value. The values include the bytes just outside each allowed
  range.
  """
  fun name(): String => "request/github-token/rejects"

  fun ref apply(h: TestHelper) =>
    let values: Array[String] val =
      [ ""; "ghp_abc\n"; "ghp_abc\r\nX-Injected: 1"; "ghp abc"; "ghp\tabc"
        "\x00"; "\x7F"; "tökén"; "=abc"; "ab=c"; "="; "=="; "ab@c"; "ab[c"
        "ab`c"; "ab{c"; "ab:c"; "ab*c"; "ab,c"; "ab^c"; "ab}c"
        "abc=\n" ]
    let expected =
      match \exhaustive\ _TokenRejection("")
      | let m: String => m
      | None =>
        h.fail("Expected \"\" to be rejected with one message")
        return
      end
    h.assert_true(expected.size() > 0)
    for (index, value) in values.pairs() do
      match \exhaustive\ _TokenRejection(value)
      | let m: String =>
        h.assert_eq[String](expected, m, "value " + index.string())
      | None =>
        h.fail("Expected value " + index.string()
          + " to be rejected with one message")
      end
    end

class \nodoc\ iso _TestGitHubTokenAcceptsProperty is UnitTest
  """
  Any non-empty run of token characters followed by any number of `=` is
  accepted, and the token gives back the same string.
  """
  fun name(): String => "request/github-token/accepts-property"

  fun ref apply(h: TestHelper) ? =>
    h.for_all2[String, USize](
      recover val
        Generators.byte_string(Generators.one_of[U8](_TokenChars()), 1, 40)
      end,
      recover val Generators.usize(0, 3) end)(
      {(body, padding, h) =>
        let value: String val =
          recover val
            let s = String
            s.append(body)
            var i: USize = 0
            while i < padding do
              s.push('=')
              i = i + 1
            end
            s
          end
        match \exhaustive\ MakeGitHubToken(value)
        | let t: GitHubToken =>
          h.assert_eq[String](value, t())
        | let _: ct.ValidationFailure =>
          h.fail("Expected a token of " + value.size().string()
            + " valid bytes to be accepted")
        end
      })?

class \nodoc\ iso _TestGitHubTokenRejectsOutsideByteProperty is UnitTest
  """
  Putting any byte that is neither a token character nor `=` anywhere in a
  valid token, including inside or after its `=` padding, makes it invalid.
  The bad byte is biased toward the bytes just outside each allowed range.
  """
  fun name(): String =>
    "request/github-token/rejects-outside-byte-property"

  fun ref apply(h: TestHelper) ? =>
    let chars = _TokenChars()
    let boundary: Array[U8] val =
      [ as U8: '@'; '['; '`'; '{'; '}'; ':'; '*'; ','; '^'; 0x00; 0x7F; 0x80
        0xFF ]
    h.for_all4[String, USize, USize, U8](
      recover val
        Generators.byte_string(Generators.one_of[U8](chars), 1, 40)
      end,
      recover val Generators.usize(0, 3) end,
      recover val Generators.usize(0, 44) end,
      recover val
        Generators.frequency[U8]([
          (3, Generators.u8().filter(
            {(b)(chars) => (b, (not chars.contains(b)) and (b != '='))}))
          (1, Generators.one_of[U8](boundary))
        ])
      end)(
      {(body, padding, position, bad, h) =>
        let value: String val =
          recover val
            let s = String
            s.append(body)
            var i: USize = 0
            while i < padding do
              s.push('=')
              i = i + 1
            end
            s.insert_byte(position.min(s.size()).isize(), bad)
            s
          end
        match \exhaustive\ MakeGitHubToken(value)
        | let _: GitHubToken =>
          h.fail("Expected a token with byte " + bad.string()
            + " to be rejected")
        | let _: ct.ValidationFailure =>
          None
        end
      })?
