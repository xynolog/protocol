open Xynolog_protocol_schema

let v =
  Author.component "InferenceLimitsRequest"
    (Author.schema
       ~description:
         "Request for the inference limits of the engines one service holds a \
          client for. Answered on job:limits-requested by the worker, and on \
          gather:limits-requested and match:limits-requested by the librarian: \
          each service that holds an inference credential reports for its own \
          engines, so no other service needs one."
       ~type_:[ Object ] ~properties:[] ())
