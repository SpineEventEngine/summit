This is a part of the first milestone of Spine SDK 2.0.0.

Spine Delivery is a gRPC server that keeps the shard registry and the inbox of Spine applications.

> [!NOTE]
> This is a pre-release. The API may change before `2.0.0`.

### Artifacts

The artifacts are published under the version `2.0.0-M1`, for example `io.spine.delivery:spine-delivery-server:2.0.0-M1`,
to the Maven repository:

```text
https://europe-maven.pkg.dev/spine-event-engine/releases
```

The server image is public:

```text
europe-docker.pkg.dev/spine-event-engine/containers/delivery-server:v2.0.0-M1
```

### Changes since `v0.24.0`

The version moves from `0.x` to `2.0.0-M1` to match the other parts of Spine SDK.

**Breaking change**

* `AbstractDeliveryBootstrapper.init()` becomes `init(NodeId)`. The node ID must be unique among
  the running nodes. The application must also call `setStorageFactory()` or `setCatchUpStorage()`
  of the returned `DeliveryBuilder`. Otherwise, `build()` throws an `IllegalStateException`
  ([#89]).

**Other changes**

* Application nodes can learn from the server which shards have undelivered messages and
  no worker. See `ShardObservingService` in the gRPC API, and `observeAvailableShards()` of
  the JVM client ([#90]).
* The entity states of Delivery are marked as internal ([#89]).
* The dependencies are updated ([#85], [#89], [#90], [#91]).

For details, please see the [full list of changes](https://github.com/SpineEventEngine/delivery/compare/v0.24.0...v2.0.0-M1).

[#85]: https://github.com/SpineEventEngine/delivery/pull/85
[#89]: https://github.com/SpineEventEngine/delivery/pull/89
[#90]: https://github.com/SpineEventEngine/delivery/pull/90
[#91]: https://github.com/SpineEventEngine/delivery/pull/91
