import gleam/dynamic/decode
import gleam/option.{None, Some}
import offstage_suweal/record
import pont/serialize
import pont/spec
import pont/value
import suweal/identifier.{Identifier}
import suweal/record.{Id, Record} as suweal_record

type Item {
  Item(id: identifier.Identifier(Item), name: String)
}

fn item_id(item: Item) -> identifier.Identifier(Item) {
  item.id
}

fn item_spec() -> spec.Spec {
  spec.string_enum(["item"])
}

fn item_serializer() -> serialize.Serializer(Item) {
  serialize.Serializer(
    decoder: {
      use id <- decode.field("id", identifier.decoder())
      use name <- decode.field("name", decode.string)
      decode.success(Item(id, name))
    },
    encoder: fn(item) {
      value.object([
        #("id", value.string(identifier.to_string(item.id))),
        #("name", value.string(item.name)),
      ])
    },
    spec: item_spec(),
  )
}

fn item_value(id: String, name: String) -> value.Value {
  value.object([#("id", value.string(id)), #("name", value.string(name))])
}

fn decode_value(
  serializer: serialize.Serializer(suweal_record.Record(Item)),
  input: value.Value,
) {
  decode.run(value.to_dynamic(input), serializer.decoder)
}

fn assert_union_spec(
  actual: spec.Spec,
  expected_example_type: option.Option(String),
) -> Nil {
  let assert spec.Union(variants: [id_spec, inner_spec], ..) = actual
  let assert spec.String(
    format: Some(spec.CustomFormat("identifier")),
    example: [value.String(example)],
    pattern: Some("^(?:[A-Za-z0-9_]{1,20}:)?[A-Za-z0-9]{1,20}$"),
    ..,
  ) = id_spec
  let assert Ok(parsed) = identifier.from_string(example)
  assert parsed.type_ == expected_example_type
  assert inner_spec == item_spec()
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                          serializer                                           //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn serializer_encoder_id_untyped_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  assert serializer.encoder(Id(Identifier(None, "abc123")))
    == value.String("abc123")
}

pub fn serializer_encoder_id_typed_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  assert serializer.encoder(Id(Identifier(Some("item"), "abc123")))
    == value.String("item:abc123")
}

pub fn serializer_encoder_record_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  let id = Identifier(Some("item"), "abc123")
  assert serializer.encoder(Record(id, Item(id, "Name")))
    == item_value("item:abc123", "Name")
}

pub fn serializer_decoder_full_record_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  let id = Identifier(Some("item"), "abc123")
  assert decode_value(serializer, item_value("item:abc123", "Name"))
    == Ok(Record(id, Item(id, "Name")))
}

pub fn serializer_decoder_id_only_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  assert decode_value(serializer, value.string("item:abc123"))
    == Ok(Id(Identifier(Some("item"), "abc123")))
  assert decode_value(serializer, value.string("abc123"))
    == Ok(Id(Identifier(None, "abc123")))
}

pub fn serializer_decoder_rejects_invalid_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  let assert Error(_) = decode_value(serializer, value.string("not valid"))
  let assert Error(_) = decode_value(serializer, value.string(""))
  let assert Error(_) = decode_value(serializer, value.int(1))
  let assert Error(_) = decode_value(serializer, value.object([]))
  let assert Error(_) =
    decode_value(serializer, value.object([#("id", value.string("abc123"))]))
  Nil
}

pub fn serializer_roundtrip_test() {
  let serializer = record.serializer(item_serializer(), item_id)
  let id = Identifier(Some("item"), "abc123")
  let full = Record(id, Item(id, "Name"))
  assert decode.run(
      value.to_dynamic(serializer.encoder(full)),
      serializer.decoder,
    )
    == Ok(full)
  let only_id = Id(id)
  assert decode.run(
      value.to_dynamic(serializer.encoder(only_id)),
      serializer.decoder,
    )
    == Ok(only_id)
}

pub fn serializer_spec_test() {
  assert_union_spec(
    record.serializer(item_serializer(), item_id).spec,
    Some("example"),
  )
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                       typed_serializer                                        //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

fn typed() {
  record.typed_serializer(item_serializer(), item_id, ["item", "thing"])
}

pub fn typed_serializer_encoder_id_uses_first_type_test() {
  assert typed().encoder(Id(Identifier(None, "abc123")))
    == value.String("item:abc123")
  assert typed().encoder(Id(Identifier(Some("other"), "abc123")))
    == value.String("item:abc123")
}

pub fn typed_serializer_encoder_id_without_types_test() {
  let serializer = record.typed_serializer(item_serializer(), item_id, [])
  assert serializer.encoder(Id(Identifier(None, "abc123")))
    == value.String("abc123")
  assert serializer.encoder(Id(Identifier(Some("x"), "abc123")))
    == value.String("x:abc123")
}

pub fn typed_serializer_encoder_record_test() {
  let id = Identifier(Some("thing"), "abc123")
  assert typed().encoder(Record(id, Item(id, "Name")))
    == item_value("thing:abc123", "Name")
}

pub fn typed_serializer_decoder_full_record_test() {
  let id = Identifier(Some("item"), "abc123")
  assert decode_value(typed(), item_value("item:abc123", "Name"))
    == Ok(Record(id, Item(id, "Name")))
}

pub fn typed_serializer_decoder_id_untyped_gets_first_type_test() {
  assert decode_value(typed(), value.string("abc123"))
    == Ok(Id(Identifier(Some("item"), "abc123")))
}

pub fn typed_serializer_decoder_id_allowed_types_test() {
  assert decode_value(typed(), value.string("item:abc123"))
    == Ok(Id(Identifier(Some("item"), "abc123")))
  assert decode_value(typed(), value.string("thing:abc123"))
    == Ok(Id(Identifier(Some("item"), "abc123")))
}

pub fn typed_serializer_decoder_rejects_disallowed_type_test() {
  let assert Error(_) = decode_value(typed(), value.string("other:abc123"))
  Nil
}

pub fn typed_serializer_decoder_rejects_invalid_test() {
  let assert Error(_) = decode_value(typed(), value.string("item:"))
  let assert Error(_) = decode_value(typed(), value.string("not valid"))
  let assert Error(_) = decode_value(typed(), value.bool(True))
  let assert Error(_) = decode_value(typed(), value.object([]))
  Nil
}

pub fn typed_serializer_roundtrip_test() {
  let id = Identifier(Some("item"), "abc123")
  let only_id = Id(id)
  assert decode.run(value.to_dynamic(typed().encoder(only_id)), typed().decoder)
    == Ok(only_id)
  let full = Record(id, Item(id, "Name"))
  assert decode.run(value.to_dynamic(typed().encoder(full)), typed().decoder)
    == Ok(full)
}

pub fn typed_serializer_spec_uses_first_type_test() {
  assert_union_spec(typed().spec, Some("item"))
}

pub fn typed_serializer_spec_without_types_test() {
  assert_union_spec(
    record.typed_serializer(item_serializer(), item_id, []).spec,
    Some("example"),
  )
}
