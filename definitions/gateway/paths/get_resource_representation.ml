open Xynolog_protocol_schema

(* Shared by the three routes that read a resource's bytes: this one, its
   media-token alias, and the Archivist's. None lists `Accept` among its
   parameters: OpenAPI has a reader ignore one of that name (§ Parameter
   Object), so each says in words what it does by it. *)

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

(* Which representation an answer is: not [required] where the answer may be the
   resource's description. *)
let content_location ~required : headers =
  [
    ( "Content-Location",
      {
        description =
          ("`?checksum=<checksum>`: which of the resource's representations \
            this is. Read as an address, it is this route's own with that \
            `checksum`, which answers these bytes whatever its `Accept`."
          ^ if required then "" else " The description carries none.");
        required;
        schema =
          Author.schema ~type_:[ String ]
            ~pattern:
              ("^\\?checksum=" ^ Definitions_schemas.Representation.checksum
             ^ "$")
            ();
      } );
  ]

(* Whether [Accept] said which. *)
let vary : headers =
  [
    ( "Vary",
      {
        description =
          "There when the read names no `checksum`: its `Accept` says what it \
           is given, so a cache does not give the answer to a read with \
           another.";
        required = false;
        schema =
          Author.schema ~type_:[ String ] ~enum:[ String_literal "Accept" ] ();
      } );
  ]

let accept_ranges ~required : headers =
  [
    ( "Accept-Ranges",
      {
        description =
          ("A range of these bytes may be asked for."
          ^ if required then "" else " The description carries none.");
        required;
        schema =
          Author.schema ~type_:[ String ] ~enum:[ String_literal "bytes" ] ();
      } );
  ]

let content_length : headers =
  [
    ( "Content-Length",
      {
        description = "How many bytes this answer carries.";
        required = true;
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
        required = true;
        schema =
          Author.schema ~type_:[ String ]
            ~pattern:"^bytes [0-9]+-[0-9]+/[0-9]+$" ();
      } );
  ]

let bytes : string * Xynolog_protocol_schema.Openapi.media_type =
  ("*/*", { schema = Author.schema ~type_:[ String ] ~format:Binary () })

let response headers content description :
    Xynolog_protocol_schema.Openapi.(response or_ref) =
  Inline { description; headers = Some headers; content = Some content }

(* The 200, the 206 and the 406 of a route, which states [headers] of the first
   two. *)

let whole headers =
  response
    (headers
    @ content_location ~required:false
    @ vary
    @ accept_ranges ~required:false
    @ content_length)
    [
      bytes;
      ( Definitions_schemas.Get_resource_response.media_type,
        {
          schema =
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Get_resource_response.v)
              ();
        } );
    ]

let part headers =
  response
    (headers
    @ content_location ~required:true
    @ vary
    @ accept_ranges ~required:true
    @ content_length @ content_range)
    [ bytes ]

let not_acceptable : Xynolog_protocol_schema.Openapi.(response or_ref) =
  Inline
    {
      description =
        "The read names no `checksum`, and the resource has no representation \
         of a media type its `Accept` allows. `code` says whether to come back \
         for one.";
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
                         Definitions_schemas.Representation_not_acceptable.v)
                    ();
              } );
          ];
    }

(* The header that the gateway's two routes to a resource's bytes send with
   them. *)
let cache_control : headers =
  [
    ( "Cache-Control",
      {
        description =
          "Of a read that names a `checksum`, `private, max-age=31536000, \
           immutable`: the reader's own cache may keep the bytes for a year \
           and not ask for them again. Of one that names none, `private, \
           no-cache`: it asks each time, since the resource may be given new \
           content, a representation the read's `Accept` prefers, or an \
           annotation that its description tells of. `private`: no shared \
           cache may keep them, since it answers other people too, and would \
           give them the bytes once the credential has expired, or with no \
           credential at all.";
        required = true;
        schema =
          Author.schema ~type_:[ String ]
            ~enum:
              [
                String_literal "private, max-age=31536000, immutable";
                String_literal "private, no-cache";
              ]
            ();
      } );
  ]

let whole_description =
  "The stored representation's bytes, verbatim, with the stored media type as \
   Content-Type (`application/octet-stream` when none is recorded); or the \
   resource's description. A representation may be in `application/ld+json` \
   too: one has a `Content-Location`, and the description has none."

let part_description =
  "Of a stored representation's bytes, the ones `Range` asks for: as many as \
   there are, and no others."

let v =
  Author.path_item Gateway "get-resource-representation"
    {
      get =
        Some
          {
            operation_id = "getResourceRepresentation";
            summary =
              "Get a resource's stored representation (the pipe), or its \
               description";
            description =
              "Returns the bytes of one of the resource's representations, \
               verbatim, with the stored media type in Content-Type \
               (`application/octet-stream` when the stored metadata carries \
               none). A resource's description lists each with its `rel`, its \
               media type and its `checksum`. `checksum` here names the one to \
               answer. With none named, the read's `Accept` says which \
               (contract/TRANSPORT-HTTP.md § Which representation is \
               answered): the display, unless it prefers the media type of \
               another. Nothing is transcoded: the bytes are the stored \
               file's, which hashes to the representation's registered \
               checksum unless somebody has changed it since. A `Range` asks \
               for one range of them (§ A range of a resource's bytes).\n\n\
               A read whose `Accept` names `application/ld+json`, and prefers \
               no other type to it, is given the resource's description in \
               JSON-LD: its descriptor and all its annotations. A read that \
               only allows that type among others, by `application/*` or \
               `*/*`, never is.\n\n\
               A read that names no `checksum` is of the resource as it is \
               now, and no cache answers it unasked. A reader that must have \
               the same bytes again names their `checksum`.";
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
                           by the `checksum` its description gives it, \
                           whatever the read's `Accept`. Absent, the one its \
                           `Accept` prefers. One that is no representation's, \
                           or no checksum, names none.";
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
                ("200", whole cache_control whole_description);
                ("206", part cache_control part_description);
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "`Resource not found` when the knowledge base has no \
                         such resource, or the path's `{id}` is not a \
                         `ResourceId` and so names none; `Resource \
                         representation not found` when it has the resource \
                         but not its bytes, and the read's `Accept` does not \
                         name the description's type, or no representation \
                         with that `checksum`.";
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
                ("406", not_acceptable);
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
