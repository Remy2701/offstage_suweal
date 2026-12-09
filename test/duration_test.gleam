import gleam/dynamic/decode
import offstage_suweal/duration
import pont/spec
import pont/value
import suweal/duration as s_duration

fn decode_value(input: value.Value) {
  decode.run(value.to_dynamic(input), duration.serializer().decoder)
}

fn duration_value() -> value.Value {
  value.string("1y2w3d4h5m6s7ms8us9ns")
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                            Encoder                                            //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn encoder_test() {
  assert duration.serializer().encoder(s_duration.Duration(
      nanoseconds: 9,
      microseconds: 8,
      milliseconds: 7,
      seconds: 6,
      minutes: 5,
      hours: 4,
      days: 3,
      weeks: 2,
      years: 1,
    ))
    == duration_value()
}

pub fn encoder_zero_test() {
  assert duration.serializer().encoder(duration.zero()) == value.string("0ns")
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                            Decoder                                            //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn decoder_test() {
  assert decode_value(duration_value())
    == Ok(s_duration.Duration(
      nanoseconds: 9,
      microseconds: 8,
      milliseconds: 7,
      seconds: 6,
      minutes: 5,
      hours: 4,
      days: 3,
      weeks: 2,
      years: 1,
    ))
}

pub fn empty_decoder_test() {
  assert decode_value(value.string("")) == Ok(duration.zero())
}

pub fn roundtrip_test() {
  let serializer = duration.serializer()
  let original =
    s_duration.Duration(
      nanoseconds: 9,
      microseconds: 8,
      milliseconds: 7,
      seconds: 6,
      minutes: 5,
      hours: 4,
      days: 3,
      weeks: 2,
      years: 1,
    )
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
  assert duration.serializer().spec
    == spec.string()
    |> spec.with_format(spec.CustomFormat("duration"))
}
