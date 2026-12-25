let v =
  Get_resource_events.reading ~name:"get-principal-events"
    ~operation_id:"getPrincipalEvents" ~of_:"a principal"
    ~id:
      ( "principalDid",
        "The DID of the person or the agent whose stream is read; \
         percent-encoded, so the `%` of its own escapes is written `%25`.",
        Definitions_schemas.Principal_did.v )
    ()
