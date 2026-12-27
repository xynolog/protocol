open Xynolog_protocol_schema

let v =
  Author.component "InferenceLimitsRequest"
    (Author.schema
       ~description:
         "Request for the inference limits of the engines the librarian holds \
          a client for, on gather:limits-requested and match:limits-requested. \
          Whoever runs a worker says the limits of its engine as it registers \
          it (JobWorker)."
       ~type_:[ Object ] ~properties:[] ())
