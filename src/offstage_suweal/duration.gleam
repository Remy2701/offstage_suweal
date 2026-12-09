import pont/serialize
import pont/spec
import pont/value
import suweal/duration
import suweal/surreal_ql

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                   Export from surreal/point                                   //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// Redefined from surreal/point
pub type Duration =
  duration.Duration

/// Redefined from surreal/point
pub const create = duration.Duration

pub const zero = duration.zero

pub const nanoseconds = duration.nanoseconds

pub const microseconds = duration.microseconds

pub const milliseconds = duration.milliseconds

pub const seconds = duration.seconds

pub const minutes = duration.minutes

pub const hours = duration.hours

pub const days = duration.days

pub const weeks = duration.weeks

pub const years = duration.years

/// Redefined from surreal/point
pub const decoder = duration.decoder

/// Redefined from surreal/point
pub const to_json = duration.to_json

/// Redefined from surreal/point
pub const to_surql = surreal_ql.Duration

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                        Extra Functions                                        //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// The OpenAPI specifications for the `Duration` type.
fn openapi_spec() -> spec.Spec {
  spec.string()
  |> spec.with_format(spec.CustomFormat("duration"))
}

/// The serializer for Point
pub fn serializer() -> serialize.Serializer(Duration) {
  serialize.Serializer(
    decoder: duration.decoder(),
    encoder: fn(duration: Duration) {
      value.string(duration.to_string(duration))
    },
    spec: openapi_spec(),
  )
}
