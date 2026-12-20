open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_search_cases

let v =
  Author.table "librarian" "search-cases" ~stamp
    {
      comment =
        "What a search of resources by text answers, as every implementation \
         of the Librarian must answer it: what the search is given, what each \
         store answers, and the page. Every Librarian runs every case and \
         fails on a difference, in whatever language it is written. A case has \
         one of two parts, `search` or `preview`. WHAT A SEARCH STATES. \
         `filters` are what the search is given: its `search` text and, where \
         given, `archived`, `entityType`, `offset` and `limit`. \
         `semanticFloor` is the floor the Librarian is configured with. Each \
         store the search asks is stated with what it is `asked` and with what \
         it `answers`, or that it `fails`. A store a case does not state is \
         not asked, and a runner fails if it is. `graph` is the graph's \
         listing of resources: it answers one page of `resources` and the \
         `total` of all that match. `embedding` is the embedding of a text: it \
         is asked with the text and answers a vector. `index` is the vector \
         index's search of the chunks of resources: it is asked with an \
         `embedding` and a `limit`, and with `entityTypes` where it is to \
         answer chunks of resources of those types alone, and answers hits, \
         one for a chunk, each with its `id`, the `resourceId` of the resource \
         the chunk is of, its `score` and the chunk's `text`. `hydrated` is \
         the hits read back as resources, one entry for each resource read, in \
         the order they are read: `graph` is what the graph answers for that \
         resource, a description or null, and `view` is what the views answer \
         for it, a view or null. An entry with no `view` says the views are \
         not asked for that resource. `page` is the answer: its `resources`, \
         its `total` and its `matchKind`. `fails` in place of a page says the \
         search fails. THE RULE OF A SEARCH. The text is searched without the \
         spaces before and after it. A text that is then empty finds nothing: \
         the page has no resources, a total of 0 and is `lexical`, and no \
         store is asked. Otherwise the graph is asked with the text, with \
         `archived` where it is given, with `entityTypes` holding the one \
         entity type where one is given, with the `offset`, which is 0 where \
         none is given, and with the `limit`, which is 50 where none is given. \
         Where the graph fails the search fails. Where the graph's total is \
         more than 0, or the offset is more than 0, the page is the graph's \
         answer and is `lexical`, and nothing else is asked. So it is for a \
         search given `archived` as true: the index holds no chunk of an \
         archived resource, and is not asked for one. Otherwise nothing \
         matched on the first page, and the index answers. The text is \
         embedded once. The index is asked with that embedding and a limit of \
         four times the page's limit, and, where the search is given an entity \
         type, for chunks of resources of that type alone. A search given \
         `archived` as false is asked of it as one given no `archived` is: \
         every chunk it holds is of a resource that is not archived. Its hits \
         are folded to one for each resource: the hit with the highest score, \
         with that chunk's text, and of two with the same score the one the \
         index answered first. A resource is kept when its score is the floor \
         or more. The kept are ordered by score, highest first, and by nothing \
         else. `total` is how many are kept. The first `limit` of them are \
         read back, each in turn: from the graph, and from the views where the \
         graph has no such resource or fails. A resource neither has is left \
         out of the page. Each resource of the page carries the text of its \
         chunk as `content`. The page is `semantic`, and it is `semantic` \
         where nothing is kept. A view that fails is a resource that is not \
         read back: it is left out of the page, and the others are read. Where \
         the embedding or the index fails, the answer is the page with no \
         resources, a total of 0, and `lexical`: a search that found nothing \
         does not become a failure. WHAT A PREVIEW STATES. The Librarian gives \
         each resource of a lexical page a preview of its text as `content`, \
         and leaves the `content` of a semantic page as it is. No case here \
         holds which page gets previews: only what a preview is. `resources` \
         are the resources. `served` is what a read of a resource's bytes \
         answers, by the resource's id: the `text` the bytes are, in UTF-8, \
         and the `contentType` they are served with, or that the read `fails`. \
         A resource that `served` does not name is not read, and a runner \
         fails if it is. `previews` is the `content` each resource is given, \
         in the order of `resources`. THE RULE OF A PREVIEW. A resource has a \
         preview when its first representation states where its bytes are \
         (`storageUri`) and has a media type whose bytes are its text. Which \
         those are is read from definitions/tables/media_types/registry.ml: a \
         type whose `textSource` is `decode`, and a `text/` type the registry \
         does not list. Its bytes are read once, by the resource's id, and \
         decoded as the content type they are served with says. The preview is \
         the first 200 characters of that text, and the whole of a text that \
         is shorter. Any other resource previews as the empty string and its \
         bytes are not read: one with no representation, one whose \
         representation states no `storageUri`, a PDF, whose text is derived \
         and not decoded, and an image, which has no text. A resource whose \
         read fails is given no `content`, which `previews` states as null: \
         that its text could not be read is not that it has none. The other \
         resources keep theirs. No text of these cases has a character outside \
         the Basic Multilingual Plane. Add a case here before changing an \
         implementation.";
      cases =
        [
          Search
            {
              why = "an empty text finds nothing, and no store is asked";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "") ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Lexical };
                    graph = None;
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "a text of spaces alone finds nothing, and no store is asked: \
                 it does not match every name that has a space";
              search =
                Page
                  {
                    filters =
                      `Assoc [ ("search", `String "   "); ("limit", `Int 10) ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Lexical };
                    graph = None;
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "a search given no offset and no limit asks the graph for the \
                 first 50, and a page the graph answers is lexical: neither \
                 the embedding nor the index is asked";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "hawk") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                              ];
                          ];
                        total = 1;
                        match_kind = Lexical;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "hawk";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers =
                               {
                                 resources =
                                   [
                                     `Assoc
                                       [
                                         ( "@context",
                                           `String "https://schema.org/" );
                                         ("@id", `String "res-a");
                                         ("name", `String "Black Hawk");
                                         ("representations", `List []);
                                       ];
                                   ];
                                 total = 1;
                               };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why = "the spaces before and after the text are not searched for";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "  black hawk  ") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                              ];
                          ];
                        total = 1;
                        match_kind = Lexical;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "black hawk";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers =
                               {
                                 resources =
                                   [
                                     `Assoc
                                       [
                                         ( "@context",
                                           `String "https://schema.org/" );
                                         ("@id", `String "res-a");
                                         ("name", `String "Black Hawk");
                                         ("representations", `List []);
                                       ];
                                   ];
                                 total = 1;
                               };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "every filter is the graph's to apply, and the total is the \
                 graph's count of all that match, not of the page";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "treaty");
                          ("archived", `Bool false);
                          ("entityType", `String "Document");
                          ("offset", `Int 20);
                          ("limit", `Int 10);
                        ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-c");
                                ("name", `String "The Treaty of 1804");
                                ("entityTypes", `List [ `String "Document" ]);
                                ("archived", `Bool false);
                                ("representations", `List []);
                              ];
                          ];
                        total = 42;
                        match_kind = Lexical;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "treaty";
                                 offset = 20;
                                 limit = 10;
                                 archived = Some false;
                                 entity_types = Some [ "Document" ];
                               };
                             answers =
                               {
                                 resources =
                                   [
                                     `Assoc
                                       [
                                         ( "@context",
                                           `String "https://schema.org/" );
                                         ("@id", `String "res-c");
                                         ("name", `String "The Treaty of 1804");
                                         ( "entityTypes",
                                           `List [ `String "Document" ] );
                                         ("archived", `Bool false);
                                         ("representations", `List []);
                                       ];
                                   ];
                                 total = 42;
                               };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why = "a search for archived resources asks the graph for them";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "treaty"); ("archived", `Bool true);
                        ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-c");
                                ("name", `String "The Treaty of 1804");
                                ("archived", `Bool true);
                                ("representations", `List []);
                              ];
                          ];
                        total = 1;
                        match_kind = Lexical;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "treaty";
                                 offset = 0;
                                 limit = 50;
                                 archived = Some true;
                                 entity_types = None;
                               };
                             answers =
                               {
                                 resources =
                                   [
                                     `Assoc
                                       [
                                         ( "@context",
                                           `String "https://schema.org/" );
                                         ("@id", `String "res-c");
                                         ("name", `String "The Treaty of 1804");
                                         ("archived", `Bool true);
                                         ("representations", `List []);
                                       ];
                                   ];
                                 total = 1;
                               };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "a page past the last match is the graph's answer: no \
                 resources, and the total of what matched";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "hawk");
                          ("offset", `Int 50);
                          ("limit", `Int 50);
                        ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 3; match_kind = Lexical };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "hawk";
                                 offset = 50;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 3 };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "a later page of a search that matched nothing is empty and \
                 lexical: the index answers a first page only";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "ouranos");
                          ("offset", `Int 10);
                          ("limit", `Int 10);
                        ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Lexical };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 10;
                                 limit = 10;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "a first page that matched nothing is answered from the index: \
                 the text is embedded, the index is asked for four times the \
                 50 of the page, and the resource of the hit is the page's, \
                 with the passage that matched as its content";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String " ouranos ") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                                ( "content",
                                  `String "the sky, as the Greeks named it" );
                              ];
                          ];
                        total = 1;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "the sky, as the Greeks named it";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a search kept to an entity type that no name matches asks the \
                 index for chunks of resources of that type alone";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "ouranos");
                          ("entityType", `String "Person");
                        ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("entityTypes", `List [ `String "Person" ]);
                                ("representations", `List []);
                                ( "content",
                                  `String "the sky, as the Greeks named it" );
                              ];
                          ];
                        total = 1;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = Some [ "Person" ];
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = Some [ "Person" ];
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "the sky, as the Greeks named it";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ( "entityTypes",
                                             `List [ `String "Person" ] );
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a search kept to archived resources that no name matches is \
                 the graph's answer, empty and lexical: the index holds no \
                 chunk of an archived resource, and neither the embedding nor \
                 the index is asked";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "ouranos"); ("archived", `Bool true);
                        ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Lexical };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = Some true;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "a search kept to resources that are not archived, and that no \
                 name matches, asks the index as a search with no such filter \
                 does";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [
                          ("search", `String "ouranos");
                          ("archived", `Bool false);
                        ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Semantic };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = Some false;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers = [];
                           });
                    hydrated = Some [];
                  };
            };
          Search
            {
              why =
                "an index that answers no hits gives a semantic page with no \
                 resources";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Semantic };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers = [];
                           });
                    hydrated = Some [];
                  };
            };
          Search
            {
              why =
                "the hits of one resource's chunks are folded to one: the \
                 resource is on the page once, with the score and the text of \
                 its best chunk, wherever that chunk came among the hits";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                                ("content", `String "the best chunk of a");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "the only chunk of b");
                              ];
                          ];
                        total = 2;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.625;
                                   text = "the first chunk of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.75;
                                   text = "the only chunk of b";
                                 };
                                 {
                                   id = "point-a-1";
                                   resource_id = "res-a";
                                   score = 0.875;
                                   text = "the best chunk of a";
                                 };
                                 {
                                   id = "point-a-2";
                                   resource_id = "res-a";
                                   score = 0.5;
                                   text = "the last chunk of a";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "of two chunks of one resource with the same score, the text \
                 is that of the one the index answered first";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                                ("content", `String "answered first");
                              ];
                          ];
                        total = 1;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "answered first";
                                 };
                                 {
                                   id = "point-a-1";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "answered second";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a page of 3 asks the index for 12, and takes the 3 best of \
                 the 5 resources at or above the floor: the total is the 5, \
                 and the two past the page are not read back";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [ ("search", `String "ouranos"); ("limit", `Int 3) ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                                ("content", `String "a passage of a");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "a passage of b");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-c");
                                ("name", `String "The Treaty of 1804");
                                ("representations", `List []);
                                ("content", `String "a passage of c");
                              ];
                          ];
                        total = 5;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 3;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 12;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.875;
                                   text = "a passage of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.75;
                                   text = "a passage of b";
                                 };
                                 {
                                   id = "point-c-0";
                                   resource_id = "res-c";
                                   score = 0.6875;
                                   text = "a passage of c";
                                 };
                                 {
                                   id = "point-d-0";
                                   resource_id = "res-d";
                                   score = 0.625;
                                   text = "a passage of d";
                                 };
                                 {
                                   id = "point-e-0";
                                   resource_id = "res-e";
                                   score = 0.5;
                                   text = "a passage of e";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                          {
                            resource = "res-c";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-c");
                                           ("name", `String "The Treaty of 1804");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "the page's limit counts resources and not chunks: a page of 1 \
                 asks the index for 4, three of the four hits are chunks of \
                 one resource, and the page is the best of the 2 resources \
                 they fold to";
              search =
                Page
                  {
                    filters =
                      `Assoc
                        [ ("search", `String "ouranos"); ("limit", `Int 1) ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "the only chunk of b");
                              ];
                          ];
                        total = 2;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 1;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 4;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "the best chunk of a";
                                 };
                                 {
                                   id = "point-a-1";
                                   resource_id = "res-a";
                                   score = 0.6875;
                                   text = "another chunk of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.875;
                                   text = "the only chunk of b";
                                 };
                                 {
                                   id = "point-a-2";
                                   resource_id = "res-a";
                                   score = 0.625;
                                   text = "a third chunk of a";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a resource above the floor and one at it are answers, and one \
                 below it is not: it is not counted and not read back";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                                ("content", `String "above the floor");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "at the floor");
                              ];
                          ];
                        total = 2;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "above the floor";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.5;
                                   text = "at the floor";
                                 };
                                 {
                                   id = "point-c-0";
                                   resource_id = "res-c";
                                   score = 0.25;
                                   text = "below the floor";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "the floor is the one the Librarian is configured with: at \
                 0.75, a score of 0.625 that a floor of 0.5 would keep is \
                 below it";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.75;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ("representations", `List []);
                                ("content", `String "at the floor");
                              ];
                          ];
                        total = 1;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "at the floor";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.625;
                                   text = "below the floor";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "where every hit is below the floor the page is semantic and \
                 has no resources, and nothing is read back";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Semantic };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.375;
                                   text = "a passage of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.25;
                                   text = "a passage of b";
                                 };
                               ];
                           });
                    hydrated = Some [];
                  };
            };
          Search
            {
              why =
                "the page is in the order of the scores, highest first, \
                 whatever order the index answered in and whichever resource \
                 is the newest";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ("name", `String "Black Hawk");
                                ( "dateCreated",
                                  `String "2026-01-01T00:00:00.000Z" );
                                ("representations", `List []);
                                ("content", `String "a passage of a");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-c");
                                ("name", `String "The Treaty of 1804");
                                ( "dateCreated",
                                  `String "2026-02-01T00:00:00.000Z" );
                                ("representations", `List []);
                                ("content", `String "a passage of c");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ( "dateCreated",
                                  `String "2026-03-01T00:00:00.000Z" );
                                ("representations", `List []);
                                ("content", `String "a passage of b");
                              ];
                          ];
                        total = 3;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.625;
                                   text = "a passage of b";
                                 };
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.875;
                                   text = "a passage of a";
                                 };
                                 {
                                   id = "point-c-0";
                                   resource_id = "res-c";
                                   score = 0.75;
                                   text = "a passage of c";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-a");
                                           ("name", `String "Black Hawk");
                                           ( "dateCreated",
                                             `String "2026-01-01T00:00:00.000Z"
                                           );
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                          {
                            resource = "res-c";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-c");
                                           ("name", `String "The Treaty of 1804");
                                           ( "dateCreated",
                                             `String "2026-02-01T00:00:00.000Z"
                                           );
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ( "dateCreated",
                                             `String "2026-03-01T00:00:00.000Z"
                                           );
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a hit whose resource neither the graph nor the views have is \
                 left out of the page, and the search does not fail: the index \
                 can hold a resource a moment after it is gone";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "a passage of b");
                              ];
                          ];
                        total = 2;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.875;
                                   text = "a passage of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.75;
                                   text = "a passage of b";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph = Answers { answers = None };
                            view = Some (Answers { answers = None });
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a resource the graph does not have yet is read from its view: \
                 the page has the resource as the view holds it";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ( "name",
                                  `String "Black Hawk, as the view holds it" );
                                ("representations", `List []);
                                ("content", `String "a passage of a");
                              ];
                          ];
                        total = 1;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.75;
                                   text = "a passage of a";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph = Answers { answers = None };
                            view =
                              Some
                                (Answers
                                   {
                                     answers =
                                       Some
                                         {
                                           resource =
                                             `Assoc
                                               [
                                                 ( "@context",
                                                   `String "https://schema.org/"
                                                 );
                                                 ("@id", `String "res-a");
                                                 ( "name",
                                                   `String
                                                     "Black Hawk, as the view \
                                                      holds it" );
                                                 ("representations", `List []);
                                               ];
                                           annotations =
                                             {
                                               resource_id = "res-a";
                                               annotations = [];
                                               version = 1;
                                               updated_at =
                                                 "2026-01-01T00:00:00.000Z";
                                             };
                                           last_sequence = 1;
                                         };
                                   });
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a graph that fails for one resource is read past: that \
                 resource is read from its view, and the next from the graph";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-a");
                                ( "name",
                                  `String "Black Hawk, as the view holds it" );
                                ("representations", `List []);
                                ("content", `String "a passage of a");
                              ];
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "a passage of b");
                              ];
                          ];
                        total = 2;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.875;
                                   text = "a passage of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.75;
                                   text = "a passage of b";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph = Fails;
                            view =
                              Some
                                (Answers
                                   {
                                     answers =
                                       Some
                                         {
                                           resource =
                                             `Assoc
                                               [
                                                 ( "@context",
                                                   `String "https://schema.org/"
                                                 );
                                                 ("@id", `String "res-a");
                                                 ( "name",
                                                   `String
                                                     "Black Hawk, as the view \
                                                      holds it" );
                                                 ("representations", `List []);
                                               ];
                                           annotations =
                                             {
                                               resource_id = "res-a";
                                               annotations = [];
                                               version = 1;
                                               updated_at =
                                                 "2026-01-01T00:00:00.000Z";
                                             };
                                           last_sequence = 1;
                                         };
                                   });
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "a view that fails is read past: its resource is left out of \
                 the page, the hit after it is read back, and the total still \
                 counts both";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page =
                      {
                        resources =
                          [
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", `String "res-b");
                                ("name", `String "Keokuk");
                                ("representations", `List []);
                                ("content", `String "a passage of b");
                              ];
                          ];
                        total = 2;
                        match_kind = Semantic;
                      };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                             answers =
                               [
                                 {
                                   id = "point-a-0";
                                   resource_id = "res-a";
                                   score = 0.875;
                                   text = "a passage of a";
                                 };
                                 {
                                   id = "point-b-0";
                                   resource_id = "res-b";
                                   score = 0.75;
                                   text = "a passage of b";
                                 };
                               ];
                           });
                    hydrated =
                      Some
                        [
                          {
                            resource = "res-a";
                            graph = Answers { answers = None };
                            view = Some Fails;
                          };
                          {
                            resource = "res-b";
                            graph =
                              Answers
                                {
                                  answers =
                                    Some
                                      (`Assoc
                                         [
                                           ( "@context",
                                             `String "https://schema.org/" );
                                           ("@id", `String "res-b");
                                           ("name", `String "Keokuk");
                                           ("representations", `List []);
                                         ]);
                                };
                            view = None;
                          };
                        ];
                  };
            };
          Search
            {
              why =
                "an embedding that fails leaves the search what it was, empty \
                 and lexical, and not a failure: the index is not asked";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Lexical };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding = Some (Fails { asked = "ouranos" });
                    index = None;
                    hydrated = None;
                  };
            };
          Search
            {
              why =
                "an index that fails leaves the search empty and lexical too, \
                 and nothing is read back";
              search =
                Page
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    page = { resources = []; total = 0; match_kind = Lexical };
                    graph =
                      Some
                        (Answers
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                             answers = { resources = []; total = 0 };
                           });
                    embedding =
                      Some
                        (Answers
                           { asked = "ouranos"; answers = [ 0.5; 0.25; 0.125 ] });
                    index =
                      Some
                        (Fails
                           {
                             asked =
                               {
                                 embedding = [ 0.5; 0.25; 0.125 ];
                                 limit = 200;
                                 entity_types = None;
                               };
                           });
                    hydrated = Some [];
                  };
            };
          Search
            {
              why =
                "a graph that fails to list fails the search: there is no \
                 page, and the index is not asked in its place";
              search =
                Fails
                  {
                    filters = `Assoc [ ("search", `String "ouranos") ];
                    semantic_floor = 0.5;
                    graph =
                      Some
                        (Fails
                           {
                             asked =
                               {
                                 search = "ouranos";
                                 offset = 0;
                                 limit = 50;
                                 archived = None;
                                 entity_types = None;
                               };
                           });
                    embedding = None;
                    index = None;
                    hydrated = None;
                  };
            };
          Preview
            {
              why =
                "a text longer than 200 characters previews as its first 200";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "Black Hawk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/plain");
                                    ( "storageUri",
                                      `String "file://black-hawk.txt" );
                                    ("checksum", `String "sha256:res-a");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served =
                    [
                      ( "res-a",
                        Answers
                          {
                            text =
                              "01234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789 \
                               and what is past the cut";
                            content_type = "text/plain";
                          } );
                    ];
                  previews =
                    [
                      Some
                        "01234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789";
                    ];
                };
            };
          Preview
            {
              why =
                "a text shorter than 200 characters previews whole, and each \
                 resource is read once, by its id: plain text and Markdown are \
                 both text";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "Black Hawk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/plain");
                                    ( "storageUri",
                                      `String "file://black-hawk.txt" );
                                    ("checksum", `String "sha256:res-a");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-b");
                          ("name", `String "Keokuk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/markdown");
                                    ("storageUri", `String "file://keokuk.md");
                                    ("checksum", `String "sha256:res-b");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served =
                    [
                      ( "res-a",
                        Answers
                          {
                            text = "Black Hawk was a Sauk leader.";
                            content_type = "text/plain";
                          } );
                      ( "res-b",
                        Answers
                          {
                            text = "# Keokuk\n\nA Sauk chief.";
                            content_type = "text/markdown";
                          } );
                    ];
                  previews =
                    [
                      Some "Black Hawk was a Sauk leader.";
                      Some "# Keokuk\n\nA Sauk chief.";
                    ];
                };
            };
          Preview
            {
              why =
                "a text with nothing in it previews as the empty string, and \
                 its bytes are read";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "Black Hawk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/plain");
                                    ( "storageUri",
                                      `String "file://black-hawk.txt" );
                                    ("checksum", `String "sha256:res-a");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served =
                    [
                      ( "res-a",
                        Answers { text = ""; content_type = "text/plain" } );
                    ];
                  previews = [ Some "" ];
                };
            };
          Preview
            {
              why =
                "a text type the registry does not list is still text: it is \
                 read and previewed";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "A manual page");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/troff");
                                    ("storageUri", `String "file://manual.1");
                                    ("checksum", `String "sha256:res-a");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served =
                    [
                      ( "res-a",
                        Answers
                          {
                            text = ".TH XYNOLOG 1";
                            content_type = "text/troff";
                          } );
                    ];
                  previews = [ Some ".TH XYNOLOG 1" ];
                };
            };
          Preview
            {
              why =
                "a PDF previews as the empty string and its bytes are not \
                 read: its text is derived from them, not decoded";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-c");
                          ("name", `String "The Treaty of 1804");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "application/pdf");
                                    ("storageUri", `String "file://treaty.pdf");
                                    ("checksum", `String "sha256:res-c");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served = [];
                  previews = [ Some "" ];
                };
            };
          Preview
            {
              why =
                "an image previews as the empty string and its bytes are not \
                 read: it has no text";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-d");
                          ("name", `String "A map of Saukenuk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "image/png");
                                    ("storageUri", `String "file://saukenuk.png");
                                    ("checksum", `String "sha256:res-d");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served = [];
                  previews = [ Some "" ];
                };
            };
          Preview
            {
              why =
                "a type the registry does not list, and that is not a text \
                 type, has no text: the empty string, and no read";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-e");
                          ("name", `String "An unknown thing");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "mediaType",
                                      `String "application/x-unlisted" );
                                    ("storageUri", `String "file://thing.bin");
                                    ("checksum", `String "sha256:res-e");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served = [];
                  previews = [ Some "" ];
                };
            };
          Preview
            {
              why =
                "a resource with no representation has no bytes: the empty \
                 string, and no read";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "Black Hawk");
                          ("representations", `List []);
                        ];
                    ];
                  served = [];
                  previews = [ Some "" ];
                };
            };
          Preview
            {
              why =
                "a representation that does not state where its bytes are has \
                 none to read: the empty string, and no read";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "Black Hawk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/plain");
                                    ("checksum", `String "sha256:res-a");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served = [];
                  previews = [ Some "" ];
                };
            };
          Preview
            {
              why =
                "a resource whose read fails is given no preview, and the \
                 resources beside it keep theirs";
              preview =
                {
                  resources =
                    [
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-a");
                          ("name", `String "Black Hawk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/plain");
                                    ( "storageUri",
                                      `String "file://black-hawk.txt" );
                                    ("checksum", `String "sha256:res-a");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-b");
                          ("name", `String "Keokuk");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "text/plain");
                                    ("storageUri", `String "file://keokuk.txt");
                                    ("checksum", `String "sha256:res-b");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-c");
                          ("name", `String "The Treaty of 1804");
                          ( "representations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("mediaType", `String "application/pdf");
                                    ("storageUri", `String "file://treaty.pdf");
                                    ("checksum", `String "sha256:res-c");
                                    ("rel", `String "original");
                                  ];
                              ] );
                        ];
                    ];
                  served =
                    [
                      ("res-a", Fails);
                      ( "res-b",
                        Answers
                          {
                            text = "Keokuk is still here.";
                            content_type = "text/plain";
                          } );
                    ];
                  previews = [ None; Some "Keokuk is still here."; Some "" ];
                };
            };
        ];
    }
