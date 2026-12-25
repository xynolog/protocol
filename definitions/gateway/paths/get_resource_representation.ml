open Xynolog_protocol_schema

(* Shared by the three routes that read a resource's bytes: this one, its
   media-token alias, and the Archivist's. *)

let optional_header name description :
    Xynolog_protocol_schema.Openapi.(parameter or_ref) =
  Inline
    {
      name;
      in_ = Header;
      required = false;
      description = Some description;
      schema = Author.schema ~type_:[ String ] ();
    }

let range =
  optional_header "Range"
    "Asks for one range of the bytes in place of the whole (RFC 9110 § 14.2): \
     `bytes=<first>-<last>`, `bytes=<first>-` for every byte from `<first>` \
     on, or `bytes=-<count>` for the last `<count>`. The first byte is 0. \
     contract/TRANSPORT-HTTP.md § A range of a resource's bytes says how each \
     is answered, and which are ignored."

let if_range =
  optional_header "If-Range"
    "Asks for the range only if the bytes are still those this validator names \
     (RFC 9110 § 13.1.5). No answer here carries a validator, so none can \
     match, and the whole is answered."

type headers = (string * Xynolog_protocol_schema.Openapi.header) list

let length_and_ranges : headers =
  [
    ( "Accept-Ranges",
      {
        description = "A range of these bytes may be asked for.";
        schema =
          Author.schema ~type_:[ String ] ~enum:[ String_literal "bytes" ] ();
      } );
    ( "Content-Length",
      {
        description = "How many bytes this answer carries.";
        schema = Author.schema ~type_:[ String ] ~pattern:"^[0-9]+$" ();
      } );
  ]

let content_range : headers =
  [
    ( "Content-Range",
      {
        description =
          "`bytes <from>-<to>/<length>`: the first byte sent and the last, \
           counted from 0, and how many the representation holds.";
        schema =
          Author.schema ~type_:[ String ]
            ~pattern:"^bytes [0-9]+-[0-9]+/[0-9]+$" ();
      } );
  ]

let bytes_response headers description :
    Xynolog_protocol_schema.Openapi.(response or_ref) =
  Inline
    {
      description;
      headers = Some headers;
      content =
        Some
          [
            ( "*/*",
              { schema = Author.schema ~type_:[ String ] ~format:Binary () } );
          ];
    }

(* The 200 and the 206 of a route that states [headers] of both. *)

let whole headers = bytes_response (headers @ length_and_ranges)
let part headers = bytes_response (headers @ length_and_ranges @ content_range)

(* What the gateway's two routes answer alike; only `Cache-Control` differs. *)

let link_and_cache_control directives description : headers =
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
        description;
        schema =
          Author.schema ~type_:[ String ] ~enum:[ String_literal directives ] ();
      } );
  ]

let whole_description =
  "The stored representation's bytes, verbatim, with the stored media type as \
   Content-Type (`application/octet-stream` when none is recorded)."

let part_description =
  "Of those bytes, the ones `Range` asks for: as many as there are, and no \
   others."

let private_headers =
  link_and_cache_control "private, max-age=31536000, immutable"
    "May be kept for a year and not asked for again; `private` because this \
     route is bearer-authenticated and a shared cache must not serve it to \
     anyone else."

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
               read, and there is no content negotiation and no transcoding: \
               the bytes are the stored file's, which hashes to the \
               representation's registered checksum unless somebody has \
               changed it since. A `Range` asks for one range of them \
               (contract/TRANSPORT-HTTP.md § A range of a resource's bytes).\n\n\
               The resource's JSON-LD description (descriptor + annotations) \
               lives at GET /resources/{id}/jsonld; every content response \
               advertises it via a `Link: rel=\"describedby\"` header.\n\n\
               Responses carry `Cache-Control: private, max-age=31536000, \
               immutable`: `private` because this route is \
               bearer-authenticated. So a cache may go on answering with the \
               bytes it holds after the resource is given new content. A \
               reader that must have the new bytes names their `checksum`.";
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
                  range;
                  if_range;
                ];
            request_body = None;
            responses =
              [
                ("200", whole private_headers whole_description);
                ("206", part private_headers part_description);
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
                ("416", Ref (Author.file_ref Range_not_satisfiable.v));
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
