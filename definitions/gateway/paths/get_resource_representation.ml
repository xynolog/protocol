open Xynolog_protocol_schema

(* The headers that the gateway's two routes to a resource's bytes send with
   them. *)
let link_and_cache_control :
    (string * Xynolog_protocol_schema.Openapi.header) list =
  [
    ( "Link",
      {
        description =
          "`</resources/{id}/jsonld>; rel=\"describedby\"; \
           type=\"application/ld+json\"` — where the resource's JSON-LD \
           description is.";
        schema = Author.schema ~type_:[ String ] ();
      } );
    ( "Cache-Control",
      {
        description =
          "The reader's own cache may keep the bytes for a year and not ask \
           for them again. `private`: no shared cache may keep them, since it \
           answers other people too, and would give them the bytes once the \
           credential has expired, or with no credential at all.";
        schema =
          Author.schema ~type_:[ String ]
            ~enum:[ String_literal "private, max-age=31536000, immutable" ]
            ();
      } );
  ]

let v =
  Author.path_item Gateway "get-resource-representation"
    {
      get =
        Some
          {
            operation_id = "getResourceRepresentation";
            summary = "Get a resource's stored representation (the pipe)";
            description =
              "Returns the bytes of the resource's display, verbatim, with the \
               stored media type in Content-Type (`application/octet-stream` \
               when the stored metadata carries none). A resource may hold \
               other representations: its description lists each with its \
               `rel`, its media type and its `checksum`, and `checksum` here \
               asks for one. The client chooses; the Accept header is never \
               read, and there is no content negotiation and no transcoding, \
               so the served bytes always hash to the representation's \
               registered checksum.\n\n\
               The resource's JSON-LD description (descriptor + annotations) \
               lives at GET /resources/{id}/jsonld; every content response \
               advertises it via a `Link: rel=\"describedby\"` header.";
            tags = Some [ "Resources" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "id";
                      in_ = Path;
                      required = true;
                      description = None;
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "checksum";
                      in_ = Query;
                      required = false;
                      description =
                        Some
                          "Which of the resource's representations to answer, \
                           by the `checksum` its description gives it. Absent, \
                           the display. One that is no representation's, or no \
                           checksum, names none.";
                      schema = Author.schema ~type_:[ String ] ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description =
                        "The stored representation's bytes, verbatim, with the \
                         stored media type as Content-Type \
                         (`application/octet-stream` when none is recorded).";
                      headers = Some link_and_cache_control;
                      content =
                        Some
                          [
                            ( "*/*",
                              {
                                schema =
                                  Author.schema ~type_:[ String ] ~format:Binary
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "`Resource not found` when the knowledge base has no \
                         such resource, or the path's `{id}` is not a \
                         `ResourceId` and so names none; `Resource \
                         representation not found` when it has the resource \
                         but not its bytes, or no representation with that \
                         `checksum`.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
