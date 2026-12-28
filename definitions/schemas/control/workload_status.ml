open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkloadStatus"
    (Author.schema ~title:"WorkloadStatus"
       ~description:
         "A knowledge base's operational readings from Collector metrics. \
          Request-tracking occupancy and queue depth are current gauges; \
          completed and failed are the workers' counters, each since its own \
          process started. Missing readings are unknown, never zero."
       ~type_:[ Object ]
       ~properties:
         [
           ( "ledger",
             Author.schema
               ~description:
                 "The Gateway's request tracking: correlation IDs it currently \
                  holds so replies can be routed to the app client that sent \
                  each request, and the tracking capacity."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "claims",
                     Author.schema
                       ~description:
                         "Number of request IDs currently held to route \
                          replies to their requesting app clients. Includes \
                          requests still waiting for a reply and recently \
                          answered requests still within the tracking window."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "capacity",
                     Author.schema
                       ~description:
                         "The maximum number of IDs held in this Gateway's \
                          local tracking projection."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "claims"; "capacity" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "queue",
             Author.schema
               ~description:
                 "Current Dispatcher depth and, when a worker has emitted \
                  counters, the work completed and failed, summed over the \
                  workers of this machine. These are different measurements \
                  and time windows."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "pending",
                     Author.schema ~description:"Jobs that nobody holds yet."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "running",
                     Author.schema
                       ~description:
                         "Jobs that somebody holds, a worker or a person."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "completed",
                     Author.schema
                       ~description:
                         "Jobs completed, by each worker since it started."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "failed",
                     Author.schema
                       ~description:
                         "Jobs finally failed, by each worker since it started."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "pending"; "running" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~additional_properties:(Boolean_schema false) ())
