open Xynolog_protocol_schema

let v =
  Author.component "BrowseEnginesRequest"
    (Author.schema
       ~description:
         "Request for the knowledge base's engines: those its Inference \
          document names"
       ~type_:[ Object ] ~properties:[] ())
