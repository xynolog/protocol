open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Resources_reader_cases
open Definitions_examples

let v =
  Author.table "resources" "reader-cases" ~stamp
    {
      comment =
        "What the readers of a resource's description answer, as every SDK's \
         readers must: `getPrimaryRepresentation`, `getPrimaryMediaType` and \
         `getResourceEntityTypes`, each spelled in its SDK's convention \
         (`getPrimaryRepresentation` is primary_representation). THE RULES. A \
         resource's `representations` is one representation or a list of them. \
         Its primary representation is its display: the one whose `rel` is \
         `display`. What it says it is for decides, and its place in the list \
         does not. A resource has one display; of a list that holds two, the \
         first is the primary one. A resource with no display, an empty list \
         among them, has no primary representation: no other representation \
         stands in for it, and one that states no `rel` is not it. A resource \
         that states no `representations`, or states one that is neither one \
         representation (an object that states its `mediaType` as text) nor a \
         list of them, is no ResourceDescriptor, and it is REFUSED: no reader \
         reads it as one with no representation. Its primary media type is the \
         primary representation's `mediaType` as it is stated, with its \
         parameters and in its letter case: nothing is taken from it. Its \
         entity types are its `entityTypes` as they are stated, in their order \
         and with nothing dropped, and an empty list where it states none. A \
         CASE is a `resource`, which is a whole ResourceDescriptor by its \
         schema \
         (definitions/schemas/components/schemas/resource_descriptor.ml), and \
         what each reader answers of it, or a `resource` the schema does not \
         allow and `refused`: true, which states nothing else but the first \
         fault in it, its `member` and its `reason`: `primaryRepresentation`, \
         the representation whole, and `primaryMediaType`, both of them absent \
         where the resource has no display; and `entityTypes`, which every \
         case states. HOW IT IS RUN. Every SDK holds each `resource` to what \
         its schema requires (the table the consumer-owned generator writes \
         from the component schemas, whose rules it states) before it decodes \
         it as the type it has of one, and names the first fault it finds as \
         it refuses it: a refused case states that fault, its `member`, the \
         way to it (the names of the members it is within, and its own, joined \
         by dots), and its `reason`, `lacks` (the resource does not carry the \
         member, or the member holds null where it may not) or `malformed` \
         (the member is not what its schema allows: of another kind, a value \
         its enumeration does not list, a text not of its pattern, a number \
         below or above its bounds, or a member a closed object does not \
         name). Of a resource with two faults, every SDK names the same one \
         first: the members a resource lacks, in the order its schema requires \
         them, before a member that is malformed. Every case that is not \
         refused has no fault, and every SDK reads it. Go's and TypeScript's \
         readers, which can be handed a resource no reply brought, refuse one \
         whose `representations` is malformed in its primary representation's \
         and primary media type's readers, as the SDK's own failure whose code \
         is `error`, naming `representations`. TypeScript's runner holds every \
         `resource` here to the schema as well, which must not allow a refused \
         one. Every runner reads every member of a case. Add a case here \
         before changing a reader.";
      cases =
        [
          Read
            {
              why =
                "representations given as a list: the display is the primary \
                 one, and it is given whole";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-list-of-two");
                    ("name", `String "A list of two");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/markdown");
                              ( "storageUri",
                                `String "file://notes/a-list-of-two.md" );
                              ("byteSize", `Int 1280);
                              ( "checksum",
                                `String
                                  "sha256:2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae"
                              );
                              ("language", `String "en");
                              ("rel", `String "display");
                            ];
                          `Assoc
                            [
                              ("mediaType", `String "application/pdf");
                              A_file.checksum 'a';
                              ( "storageUri",
                                `String "file://notes/a-list-of-two.pdf" );
                              ("rel", `String "source");
                            ];
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "text/markdown");
                       ("storageUri", `String "file://notes/a-list-of-two.md");
                       ("byteSize", `Int 1280);
                       ( "checksum",
                         `String
                           "sha256:2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae"
                       );
                       ("language", `String "en");
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "text/markdown";
              entity_types = [];
            };
          Read
            {
              why =
                "what each says it is for decides, and not the order: a \
                 thumbnail listed before the display is not the primary one";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-thumbnail-first");
                    ("name", `String "A thumbnail listed first");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "image/png");
                              A_file.checksum 'b';
                              ("width", `Int 160);
                              ("height", `Int 120);
                              ("rel", `String "thumbnail");
                            ];
                          `Assoc
                            [
                              ("mediaType", `String "application/pdf");
                              A_file.checksum 'd';
                              ("rel", `String "display");
                            ];
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "application/pdf");
                       A_file.checksum 'd';
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "application/pdf";
              entity_types = [];
            };
          Read
            {
              why =
                "a list with no display has no primary representation: neither \
                 a representation of another role nor one that states none \
                 stands in for it";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-no-display");
                    ("name", `String "No display");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ( "mediaType",
                                `String "application/vnd.apple.drawing" );
                              A_file.checksum 'a';
                              ("rel", `String "source");
                            ];
                          `Assoc
                            [
                              ("mediaType", `String "image/png");
                              A_file.checksum 'c';
                            ];
                        ] );
                  ];
              primary_representation = None;
              primary_media_type = None;
              entity_types = [];
            };
          Read
            {
              why =
                "representations given as one representation that is not the \
                 display: there is no primary one";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-one-not-the-display");
                    ("name", `String "One representation, not the display");
                    ( "representations",
                      `Assoc
                        [
                          ("mediaType", `String "image/png");
                          A_file.checksum 'b';
                          ("rel", `String "preview");
                        ] );
                  ];
              primary_representation = None;
              primary_media_type = None;
              entity_types = [];
            };
          Read
            {
              why =
                "a list that holds two displays, which no Archivist answers: \
                 the first of them is the primary one";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-two-displays");
                    ("name", `String "Two displays");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "image/svg+xml");
                              A_file.checksum 'a';
                              ("rel", `String "source");
                            ];
                          `Assoc
                            [
                              ("mediaType", `String "image/png");
                              A_file.checksum 'd';
                              ("rel", `String "display");
                            ];
                          `Assoc
                            [
                              ("mediaType", `String "image/jpeg");
                              A_file.checksum 'e';
                              ("rel", `String "display");
                            ];
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "image/png");
                       A_file.checksum 'd';
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "image/png";
              entity_types = [];
            };
          Read
            {
              why =
                "representations given as one representation, not a list: the \
                 display, it is the primary one";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-one-not-a-list");
                    ("name", `String "One representation, not a list");
                    ( "representations",
                      `Assoc
                        [
                          ("mediaType", `String "image/png");
                          A_file.checksum 'd';
                          ("storageUri", `String "file://figures/one.png");
                          ("byteSize", `Int 2048);
                          ("rel", `String "display");
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "image/png");
                       A_file.checksum 'd';
                       ("storageUri", `String "file://figures/one.png");
                       ("byteSize", `Int 2048);
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "image/png";
              entity_types = [];
            };
          Read
            {
              why =
                "representations given as a list of one, which states its \
                 media type, its checksum and that it is the display, and \
                 nothing more";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-list-of-one");
                    ("name", `String "A list of one");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/plain");
                              A_file.checksum 'd';
                              ("rel", `String "display");
                            ];
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "text/plain");
                       A_file.checksum 'd';
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "text/plain";
              entity_types = [];
            };
          Read
            {
              why =
                "the media type is given as the representation states it: its \
                 parameters and its letter case are not taken from it";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-stated-with-a-charset");
                    ("name", `String "Stated with a charset");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ( "mediaType",
                                `String "Text/Plain; charset=ISO-8859-1" );
                              A_file.checksum 'd';
                              ("storageUri", `String "file://letters/1998.txt");
                              ("rel", `String "display");
                            ];
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "Text/Plain; charset=ISO-8859-1");
                       A_file.checksum 'd';
                       ("storageUri", `String "file://letters/1998.txt");
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "Text/Plain; charset=ISO-8859-1";
              entity_types = [];
            };
          Read
            {
              why =
                "representations given as an empty list: no representation is \
                 the primary one, there is no primary media type, and the \
                 entity types are read all the same";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-empty-list");
                    ("name", `String "An empty list");
                    ("representations", `List []);
                    ("entityTypes", `List [ `String "Concept" ]);
                  ];
              primary_representation = None;
              primary_media_type = None;
              entity_types = [ "Concept" ];
            };
          Read
            {
              why =
                "entity types are given as they are stated, in their order: \
                 they are not sorted";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-three-entity-types");
                    ("name", `String "Three entity types");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/markdown");
                              A_file.checksum 'd';
                              ("rel", `String "display");
                            ];
                        ] );
                    ( "entityTypes",
                      `List
                        [
                          `String "Person";
                          `String "Organization";
                          `String "Location";
                        ] );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "text/markdown");
                       A_file.checksum 'd';
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "text/markdown";
              entity_types = [ "Person"; "Organization"; "Location" ];
            };
          Read
            {
              why =
                "an entity type stated twice is given twice: nothing is \
                 dropped from the list";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-entity-type-twice");
                    ("name", `String "An entity type stated twice");
                    ( "representations",
                      `Assoc
                        [
                          ("mediaType", `String "text/plain");
                          A_file.checksum 'd';
                          ("rel", `String "display");
                        ] );
                    ( "entityTypes",
                      `List
                        [ `String "Person"; `String "Author"; `String "Person" ]
                    );
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "text/plain");
                       A_file.checksum 'd';
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "text/plain";
              entity_types = [ "Person"; "Author"; "Person" ];
            };
          Read
            {
              why = "entity types stated as an empty list are an empty list";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-entity-types-empty");
                    ("name", `String "Entity types stated as an empty list");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "application/pdf");
                              A_file.checksum 'd';
                              ("rel", `String "display");
                            ];
                        ] );
                    ("entityTypes", `List []);
                  ];
              primary_representation =
                Some
                  (`Assoc
                     [
                       ("mediaType", `String "application/pdf");
                       A_file.checksum 'd';
                       ("rel", `String "display");
                     ]);
              primary_media_type = Some "application/pdf";
              entity_types = [];
            };
          Read
            {
              why =
                "a resource that states only what it must: it has no primary \
                 representation and no primary media type, and its entity \
                 types, which it does not state, are an empty list";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org");
                    ("@id", `String "res-only-what-it-must");
                    ("name", `String "Only what it must");
                    ("representations", `List []);
                  ];
              primary_representation = None;
              primary_media_type = None;
              entity_types = [];
            };
          Refused
            {
              why =
                "a resource that states no representations is refused: it is \
                 no ResourceDescriptor, and no reader reads it as one with \
                 none";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res-refused");
                    ("name", `String "A resource that is no ResourceDescriptor");
                  ];
              member = "representations";
              reason = Lacks;
            };
          Refused
            {
              why =
                "a resource that states no name is refused: it lacks a member \
                 its schema requires, whatever the member";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res-refused");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/plain");
                              A_file.checksum 'c';
                            ];
                        ] );
                  ];
              member = "name";
              reason = Lacks;
            };
          Refused
            {
              why =
                "a resource whose representations is neither one \
                 representation nor a list of them is refused";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res-refused");
                    ("name", `String "A resource that is no ResourceDescriptor");
                    ("representations", `String "text/plain");
                  ];
              member = "representations";
              reason = Malformed;
            };
          Refused
            {
              why =
                "a list holding what is not a representation, which states no \
                 media type, is refused";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res-refused");
                    ("name", `String "A resource that is no ResourceDescriptor");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/plain");
                              A_file.checksum 'c';
                            ];
                          `Assoc
                            [
                              A_file.checksum 'a';
                              ( "storageUri",
                                `String "file://notes/no-media-type.txt" );
                            ];
                        ] );
                  ];
              member = "representations.mediaType";
              reason = Lacks;
            };
          Refused
            {
              why =
                "a resource with two faults is refused for the first: a member \
                 it lacks is named before one that is malformed, whatever \
                 their names";
              resource =
                `Assoc
                  [
                    ("@context", `Int 1998);
                    ("@id", `String "res-refused");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/plain");
                              A_file.checksum 'c';
                            ];
                        ] );
                  ];
              member = "name";
              reason = Lacks;
            };
          Refused
            {
              why =
                "a resource whose id is not of the form its schema states is \
                 refused, naming the id";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res refused");
                    ("name", `String "A resource that is no ResourceDescriptor");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/plain");
                              A_file.checksum 'c';
                            ];
                        ] );
                  ];
              member = "@id";
              reason = Malformed;
            };
          Refused
            {
              why =
                "a representation whose rel is none its schema lists is \
                 refused, naming the rel within the representations";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res-refused");
                    ("name", `String "A resource that is no ResourceDescriptor");
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("mediaType", `String "text/plain");
                              A_file.checksum 'd';
                              ("rel", `String "sideways");
                            ];
                        ] );
                  ];
              member = "representations.rel";
              reason = Malformed;
            };
          Refused
            {
              why =
                "a representation whose size is below the least its schema \
                 allows is refused";
              resource =
                `Assoc
                  [
                    ("@context", `String "https://schema.org/");
                    ("@id", `String "res-refused");
                    ("name", `String "A resource that is no ResourceDescriptor");
                    ( "representations",
                      `Assoc
                        [
                          ("mediaType", `String "text/plain");
                          A_file.checksum 'c';
                          ("byteSize", `Int (-1));
                        ] );
                  ];
              member = "representations.byteSize";
              reason = Malformed;
            };
        ];
    }
