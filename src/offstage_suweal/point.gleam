import pont/serialize
import pont/spec
import pont/value
import suweal/point

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                   Export from surreal/point                                   //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// Redefined from surreal/point
pub type Point =
  point.Point

/// Redefined from surreal/point
pub const create = point.Point

/// Redefined from surreal/point
pub const decoder = point.decoder

/// Redefined from surreal/point
pub const to_json = point.to_json

/// Redefined from surreal/point
pub const to_surql = point.to_surql

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                        Extra Functions                                        //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// The OpenAPI specifications for the `Point` type.
fn openapi_spec() -> spec.Spec {
  spec.object([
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

/// The serializer for Point
pub fn serializer() -> serialize.Serializer(Point) {
  serialize.Serializer(
    decoder: point.decoder(),
    encoder: fn(point: Point) {
      value.object([
        #("type", value.string("Point")),
        #(
          "coordinates",
          value.list([
            value.float(point.latitude),
            value.float(point.longitude),
          ]),
        ),
      ])
    },
    spec: openapi_spec(),
  )
}
