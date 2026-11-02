import gleam/dynamic
import gleam/dynamic/decode
import gleam/option.{None, Some}
import gleam/string
import offstage_suweal/identifier
import pont/serialize
import pont/spec
import pont/value
import suweal/identifier as suweal_identifier

fn decode_string(
  serializer: serialize.Serializer(identifier.Identifier(a)),
  input: String,
) -> Result(identifier.Identifier(a), List(decode.DecodeError)) {
  decode.run(dynamic.string(input), serializer.decoder)
}

fn assert_identifier_spec(
  spec: spec.Spec,
  expected_example_type: option.Option(String),
) -> Nil {
  let assert spec.String(
    format: Some(spec.CustomFormat("identifier")),
    default: None,
    example: [value.String(example)],
    enum_variants: [],
    pattern: Some("^(?:[A-Za-z0-9_]{1,20}:)?[A-Za-z0-9]{1,20}$"),
  ) = spec
  let assert Ok(parsed) = suweal_identifier.from_string(example)
  assert parsed.type_ == expected_example_type
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                          serializer                                           //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn serializer_encoder_untyped_test() {
  let serializer = identifier.serializer()
  assert serializer.encoder(suweal_identifier.Identifier(None, "abc123"))
    == value.String("abc123")
}

pub fn serializer_encoder_typed_test() {
  let serializer = identifier.serializer()
  assert serializer.encoder(suweal_identifier.Identifier(Some("user"), "abc123"))
    == value.String("user:abc123")
}

pub fn serializer_decoder_untyped_test() {
  assert decode_string(identifier.serializer(), "abc123")
    == Ok(suweal_identifier.Identifier(None, "abc123"))
}

pub fn serializer_decoder_typed_test() {
  assert decode_string(identifier.serializer(), "user:abc123")
    == Ok(suweal_identifier.Identifier(Some("user"), "abc123"))
}

pub fn serializer_decoder_allows_any_type_test() {
  assert decode_string(identifier.serializer(), "whatever_type:abc123")
    == Ok(suweal_identifier.Identifier(Some("whatever_type"), "abc123"))
}

pub fn serializer_decoder_rejects_invalid_test() {
  let serializer = identifier.serializer()
  let invalid = [
    "",
    "not valid",
    "user:",
    "user:abc-123",
    "abc!",
    "user:abc:def",
    string.repeat("a", 21),
  ]
  list_each_error(serializer, invalid)
}

pub fn serializer_decoder_rejects_non_string_test() {
  let serializer = identifier.serializer()
  let assert Error(_) = decode.run(dynamic.int(1), serializer.decoder)
  let assert Error(_) = decode.run(dynamic.nil(), serializer.decoder)
  Nil
}

pub fn serializer_roundtrip_test() {
  let serializer = identifier.serializer()
  let id = suweal_identifier.Identifier(Some("user"), "abc123")
  assert decode.run(
      value.to_dynamic(serializer.encoder(id)),
      serializer.decoder,
    )
    == Ok(id)
}

pub fn serializer_roundtrip_generated_test() {
  let serializer = identifier.serializer()
  let id = suweal_identifier.generate(Some("user"))
  assert decode.run(
      value.to_dynamic(serializer.encoder(id)),
      serializer.decoder,
    )
    == Ok(id)
}

pub fn serializer_spec_test() {
  assert_identifier_spec(identifier.serializer().spec, Some("example"))
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                       typed_serializer                                        //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn typed_serializer_encoder_uses_first_type_test() {
  let serializer = identifier.typed_serializer(["user", "admin"])
  assert serializer.encoder(suweal_identifier.Identifier(None, "abc123"))
    == value.String("user:abc123")
}

pub fn typed_serializer_encoder_replaces_type_test() {
  let serializer = identifier.typed_serializer(["user", "admin"])
  assert serializer.encoder(suweal_identifier.Identifier(
      Some("other"),
      "abc123",
    ))
    == value.String("user:abc123")
}

pub fn typed_serializer_encoder_without_types_test() {
  let serializer = identifier.typed_serializer([])
  assert serializer.encoder(suweal_identifier.Identifier(None, "abc123"))
    == value.String("abc123")
  assert serializer.encoder(suweal_identifier.Identifier(Some("user"), "abc123"))
    == value.String("user:abc123")
}

pub fn typed_serializer_decoder_untyped_gets_first_type_test() {
  assert decode_string(identifier.typed_serializer(["user", "admin"]), "abc123")
    == Ok(suweal_identifier.Identifier(Some("user"), "abc123"))
}

pub fn typed_serializer_decoder_first_allowed_type_test() {
  assert decode_string(
      identifier.typed_serializer(["user", "admin"]),
      "user:abc123",
    )
    == Ok(suweal_identifier.Identifier(Some("user"), "abc123"))
}

pub fn typed_serializer_decoder_other_allowed_type_test() {
  // An allowed type that is not the first one is normalised to the first type
  assert decode_string(
      identifier.typed_serializer(["user", "admin"]),
      "admin:abc123",
    )
    == Ok(suweal_identifier.Identifier(Some("user"), "abc123"))
}

pub fn typed_serializer_decoder_rejects_disallowed_type_test() {
  let serializer = identifier.typed_serializer(["user", "admin"])
  let assert Error(_) = decode_string(serializer, "post:abc123")
  Nil
}

pub fn typed_serializer_decoder_rejects_invalid_test() {
  let serializer = identifier.typed_serializer(["user"])
  list_each_error(serializer, ["", "user:", "user:abc-123", "not valid"])
}

pub fn typed_serializer_decoder_without_types_test() {
  let serializer = identifier.typed_serializer([])
  assert decode_string(serializer, "abc123")
    == Ok(suweal_identifier.Identifier(None, "abc123"))
  let assert Error(_) = decode_string(serializer, "user:abc123")
  Nil
}

pub fn typed_serializer_roundtrip_test() {
  let serializer = identifier.typed_serializer(["user", "admin"])
  let id = suweal_identifier.Identifier(Some("user"), "abc123")
  assert decode.run(
      value.to_dynamic(serializer.encoder(id)),
      serializer.decoder,
    )
    == Ok(id)
}

pub fn typed_serializer_spec_uses_first_type_test() {
  assert_identifier_spec(
    identifier.typed_serializer(["user", "admin"]).spec,
    Some("user"),
  )
}

pub fn typed_serializer_spec_without_types_test() {
  assert_identifier_spec(identifier.typed_serializer([]).spec, Some("example"))
}

pub fn openapi_spec_test() {
  assert_identifier_spec(identifier.openapi_spec(Some("post")), Some("post"))
  assert_identifier_spec(identifier.openapi_spec(None), Some("example"))
}

fn list_each_error(
  serializer: serialize.Serializer(identifier.Identifier(a)),
  inputs: List(String),
) -> Nil {
  case inputs {
    [] -> Nil
    [input, ..rest] -> {
      let assert Error(_) = decode_string(serializer, input)
      list_each_error(serializer, rest)
    }
  }
}
