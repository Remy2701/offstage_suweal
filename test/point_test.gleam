import gleam/dynamic
import gleam/dynamic/decode
import offstage_suweal/point
import pont/spec
import pont/value

fn decode_value(input: value.Value) {
  decode.run(value.to_dynamic(input), point.serializer().decoder)
}

fn point_value(coordinates: List(value.Value)) -> value.Value {
  value.object([
    #("type", value.string("Point")),
    #("coordinates", value.list(coordinates)),
  ])
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                            Encoder                                            //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn encoder_test() {
  assert point.serializer().encoder(point.create(52.37, 4.89))
    == point_value([value.float(52.37), value.float(4.89)])
}

pub fn encoder_negative_and_zero_test() {
  assert point.serializer().encoder(point.create(-33.86, 0.0))
    == point_value([value.float(-33.86), value.float(0.0)])
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                            Decoder                                            //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn decoder_test() {
  assert decode_value(point_value([value.float(52.37), value.float(4.89)]))
    == Ok(point.create(52.37, 4.89))
}

pub fn decoder_ignores_type_field_test() {
  assert decode_value(
      value.object([
        #("coordinates", value.list([value.float(1.5), value.float(2.5)])),
      ]),
    )
    == Ok(point.create(1.5, 2.5))
}

pub fn decoder_rejects_wrong_coordinate_count_test() {
  let assert Error(_) = decode_value(point_value([]))
  let assert Error(_) = decode_value(point_value([value.float(1.0)]))
  let assert Error(_) =
    decode_value(
      point_value([value.float(1.0), value.float(2.0), value.float(3.0)]),
    )
  Nil
}

pub fn decoder_rejects_non_float_coordinates_test() {
  let assert Error(_) =
    decode_value(point_value([value.string("1.0"), value.string("2.0")]))
  let assert Error(_) = decode_value(point_value([value.int(1), value.int(2)]))
  Nil
}

pub fn decoder_rejects_missing_coordinates_test() {
  let assert Error(_) =
    decode_value(value.object([#("type", value.string("Point"))]))
  Nil
}

pub fn decoder_rejects_non_object_test() {
  let assert Error(_) = decode_value(value.string("Point"))
  let assert Error(_) = decode_value(value.null())
  let assert Error(_) = decode.run(dynamic.list([]), point.serializer().decoder)
  Nil
}

pub fn roundtrip_test() {
  let serializer = point.serializer()
  let original = point.create(-12.5, 99.25)
  assert decode.run(
      value.to_dynamic(serializer.encoder(original)),
      serializer.decoder,
    )
    == Ok(original)
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                             Spec                                              //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn spec_test() {
  assert point.serializer().spec
    == spec.object([
      spec.ObjectField(
        name: "type",
        spec: spec.string_enum(["Point"]),
        required: True,
      ),
      spec.ObjectField(
        name: "coordinates",
        spec: spec.float()
          |> spec.with_format(spec.F64Format)
          |> spec.array(),
        required: True,
      ),
    ])
}
