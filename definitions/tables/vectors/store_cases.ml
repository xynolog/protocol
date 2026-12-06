open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Vectors_store_cases

let v =
  Author.table "vectors" "store-cases" ~stamp
    {
      comment =
        "What the vector index answers after what it was told, as every \
         implementation of the index must answer: a history of writes, and \
         what each read then gives. Every store runs every case: one in \
         memory, and the Qdrant store against a real Qdrant. What a point is, \
         and how each store keys one, is specs/src/vectors/payload-cases.json. \
         A HISTORY. `writes` are done in order, on an index that holds nothing \
         and states no stamp. `resourcePut` gives a resource's `chunks` (each \
         an `index`, a `text` and an `embedding`), the `contentChecksum` of \
         the bytes they came from, the `mediaType` those bytes were read as, \
         its `entityTypes`, and `machineRead` when the text was read from \
         pixels: the resource's points become these, every point it had before \
         is gone, and so is whatever the index remembered of a decline of it. \
         `entityTypesRewritten` sets the entity types on every point of a \
         resource's chunks and changes nothing else, and \
         `annotationEntityTypesRewritten` sets them on the one point of the \
         annotation `annotationId` and changes nothing else: neither makes a \
         point where there is none. `annotationPut` gives an annotation's one \
         point: its `annotationId`, `resourceId`, `motivation` and \
         `entityTypes`, the `text` it quotes and that text's `embedding`, and \
         `machineRead` when that text was read from pixels. `resourceDeleted` \
         takes every point of a resource's chunks, and whatever the index \
         remembered of a decline of it; `annotationDeleted` takes an \
         annotation's point, and `annotationsOfResourceDeleted` takes the \
         point of every annotation on a resource. `resourceDeclined` is of a \
         resource whose bytes gave no text to index: it takes every point of \
         the resource's chunks, and has the index remember in their place the \
         `contentChecksum` of those bytes, the `mediaType` they were read as \
         and the `reason`, each as it is given. A resource has points or is \
         remembered so, and never both; one declined again is remembered as it \
         was last declined; and the points of annotations on it are touched by \
         none of this. `madeAnew` takes everything out of the index, every \
         point of both collections and everything remembered of a decline, and \
         has the index state the `stamp` given: what made its points, as \
         whoever writes the index says it, which the index keeps whole and \
         reads nothing of. READS. `reads` are made after the writes, in order, \
         and none of them changes anything; each states what it `answers`. \
         `resourcesSearched` and `annotationsSearched` search one collection \
         by an `embedding`, and `searchedByResource` searches the resources by \
         the vectors the chunks of the resource `resourceId` have. Each \
         answers a list of results, best first. A result is a `score`, the \
         `resourceId`, the `annotationId` of an annotation's point, the \
         `text`, the `entityTypes`, and `machineRead` where the point is \
         marked; its `id` is each store's own key and is not stated. A search \
         of resources by an embedding answers one result for each chunk: a \
         resource found by three of its chunks is three results. A search by a \
         resource's own vectors answers one result for each resource, with the \
         score and the text of the chunk of it that scored best against any \
         chunk of the resource searched by, and never answers that resource \
         itself. `counted` answers the number of points in both collections \
         together: what is remembered of a decline is no point, and is not \
         counted. `stampsListed` answers the stamp of every resource that has \
         points, by its id: the `contentChecksum`, the `mediaType`, the \
         `entityTypes`, and `machineRead` where its points are marked. \
         `stampRead` answers the stamp of the one resource `resourceId`, and \
         has no `answers` where that resource has no points. \
         `annotationStampsListed` answers the stamp of every annotation that \
         has a point, by its id: the `resourceId` its point says it is on, and \
         the `entityTypes` its point carries, in their order. `declinedListed` \
         answers what the index remembers of every declined resource, by its \
         id: the `contentChecksum`, the `mediaType` and the `reason`. \
         `indexStampRead` answers the stamp the index states, and has no \
         `answers` where it states none: nothing has made it anew. The stamps \
         listed, of resources and of annotations, and the declined listed are \
         sets: no order of theirs is stated. A SEARCH takes a `limit`, the \
         most results it answers, and may take a `scoreThreshold` and a \
         `filter`. A score is the cosine of the angle between two vectors, \
         whatever their lengths: 1 when they point the same way, 0 at a right \
         angle, -1 when they point opposite ways. Scores are stated to six \
         decimal places and compared within 0.000001. With a threshold, a \
         point that scores below it is not answered. A point is answered only \
         if every member of the filter holds of it. `entityTypes` keeps a \
         point that has any one of the types listed, and `excludeEntityTypes` \
         drops a point that has any one of them; an empty list of either \
         filters nothing. `resourceId` keeps the points of that resource \
         alone, and `excludeResourceId` drops them. `motivation` keeps the \
         annotations of that motivation alone. The limit counts what the \
         filter and the threshold leave. WHAT NO CASE RESTS ON. No two results \
         of one read have the same score, so no case says how a tie is broken. \
         No score equals its threshold: the in-memory store answers such a \
         point, and whether Qdrant does is Qdrant's to say. No limit is 0, \
         about which the two stores disagree. Every search by a resource's own \
         vectors has a limit well above the number of points there are, and \
         finds resources of one or two chunks: with more, Qdrant's store can \
         miss a resource the in-memory store finds. No stamp of an index has a \
         null in it: whether a Qdrant keeps one is Qdrant's to say. Add a case \
         here before changing an implementation.";
      cases =
        [
          {
            why =
              "an index nothing was written to answers nothing: no result, no \
               stamp, no annotation, nothing remembered of a decline, and a \
               count of 0. Nothing has made it anew, so it states no stamp of \
               its own";
            writes = [];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Counted { read = "counted"; answers = 0 };
                Stamps_listed { read = "stampsListed"; answers = [] };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-a"; answers = None };
                Annotation_stamps_listed
                  { read = "annotationStampsListed"; answers = [] };
                Declined_listed { read = "declinedListed"; answers = [] };
                Index_stamp_read { read = "indexStampRead"; answers = None };
              ];
          };
          {
            why =
              "a search of resources by an embedding answers one result for \
               each chunk and not one for each resource, best first; a search \
               of annotations answers annotations' points alone; and the count \
               is of the points of both";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Event" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the first chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-a";
                          text = "the second chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
                Counted { read = "counted"; answers = 4 };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a";
                            media_type = "text/markdown";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "text/markdown";
                            entity_types = [ "Person" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Event" ] }
                        );
                      ];
                  };
              ];
          };
          {
            why =
              "putting a resource's vectors replaces all it had: a resource \
               that shrinks from three chunks to one keeps no point of the \
               three, its stamp is the new one, the mark of the old text is \
               gone, and another resource's points are as they were";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first old chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second old chunk of a";
                          embedding = [ 1.; 1. ];
                        };
                        {
                          index = 2;
                          text = "the third old chunk of a";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-a1";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = Some true;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the new chunk of a";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-a2";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-a";
                          text = "the new chunk of a";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-a";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-a2";
                          media_type = "text/markdown";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                  };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a2";
                            media_type = "text/markdown";
                            entity_types = [ "Event" ];
                            machine_read = None;
                          } );
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "text/markdown";
                            entity_types = [ "Person" ];
                            machine_read = None;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "putting no chunks leaves a resource with no points, and so with \
               no stamp: the checksum and the entity types given with no chunk \
               are kept nowhere";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-a1";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks = [];
                    content_checksum = "checksum-a2";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 1 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-a"; answers = None };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "text/markdown";
                            entity_types = [ "Person" ];
                            machine_read = None;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "putting an annotation's vector again replaces its one point, \
               the vector and all of the payload: what it was first put with \
               is found by nothing";
            writes =
              [
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "first quoted by ann-1";
                    embedding = [ 1.; 0. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Linking;
                    entity_types = [ "Person" ];
                    text = "then quoted by ann-1";
                    embedding = [ 0.; 1. ];
                    machine_read = Some true;
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 1 };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Person" ] }
                        );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 0.; 1. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "then quoted by ann-1";
                          entity_types = [ "Person" ];
                          machine_read = Some true;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 0.; 1. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = Some Highlighting;
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers = [];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 0.; 1. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers = [];
                  };
              ];
          };
          {
            why =
              "rewriting a resource's entity types changes them on every one \
               of its points, and so its stamp and what a filter finds. The \
               checksum, the mark, the texts and the vectors are as they were, \
               and so are another resource's points and the resource's \
               annotations, which keep the entity types they were put with";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = Some true;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Entity_types_rewritten
                  {
                    write = "entityTypesRewritten";
                    resource_id = "res-a";
                    entity_types = [ "Question"; "Event" ];
                  };
              ];
            reads =
              [
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-a";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-a";
                          media_type = "text/markdown";
                          entity_types = [ "Question"; "Event" ];
                          machine_read = Some true;
                        };
                  };
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-b";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-b";
                          media_type = "text/markdown";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the first chunk of a";
                          entity_types = [ "Question"; "Event" ];
                          machine_read = Some true;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-a";
                          text = "the second chunk of a";
                          entity_types = [ "Question"; "Event" ];
                          machine_read = Some true;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Question" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the first chunk of a";
                          entity_types = [ "Question"; "Event" ];
                          machine_read = Some true;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-a";
                          text = "the second chunk of a";
                          entity_types = [ "Question"; "Event" ];
                          machine_read = Some true;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = Some [ "Event" ];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Counted { read = "counted"; answers = 4 };
              ];
          };
          {
            why =
              "rewriting the entity types of a resource that has no points \
               does nothing: no point is made, and the resource has no stamp";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Entity_types_rewritten
                  {
                    write = "entityTypesRewritten";
                    resource_id = "res-b";
                    entity_types = [ "Question" ];
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 1 };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-b"; answers = None };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a";
                            media_type = "text/markdown";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Question" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers = [];
                  };
              ];
          };
          {
            why =
              "rewriting an annotation's entity types changes them on its one \
               point, in the order given, and so what the listing answers of \
               it and what a filter finds. The resource it is on, its \
               motivation, the mark, the text and the vector are as they were, \
               and so are the points of its resource and of every other \
               annotation, which keep the entity types they were put with";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place"; "Person" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = Some true;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-2";
                    embedding = [ 4.; 3. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-3";
                    resource_id = "res-b";
                    motivation = Linking;
                    entity_types = [ "Person" ];
                    text = "quoted by ann-3";
                    embedding = [ 3.; 4. ];
                    machine_read = None;
                  };
                Annotation_entity_types_rewritten
                  {
                    write = "annotationEntityTypesRewritten";
                    annotation_id = "ann-1";
                    entity_types = [ "Question"; "Person" ];
                  };
              ];
            reads =
              [
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          {
                            resource_id = "res-a";
                            entity_types = [ "Question"; "Person" ];
                          } );
                        ( "ann-2",
                          { resource_id = "res-a"; entity_types = [ "Place" ] }
                        );
                        ( "ann-3",
                          { resource_id = "res-b"; entity_types = [ "Person" ] }
                        );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-a";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Question"; "Person" ];
                          machine_read = Some true;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-b";
                          annotation_id = "ann-3";
                          text = "quoted by ann-3";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = Some [ "Question" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Question"; "Person" ];
                          machine_read = Some true;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-a";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = Some Highlighting;
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-a";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Question"; "Person" ];
                          machine_read = Some true;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-a";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-a";
                          media_type = "text/markdown";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                  };
                Counted { read = "counted"; answers = 4 };
              ];
          };
          {
            why =
              "rewriting the entity types of an annotation that has no point \
               is no failure and does nothing: no point is made, and the \
               points there are keep the entity types they were put with";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Annotation_entity_types_rewritten
                  {
                    write = "annotationEntityTypesRewritten";
                    annotation_id = "ann-2";
                    entity_types = [ "Question" ];
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Place" ] }
                        );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = Some [ "Question" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers = [];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Question" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers = [];
                  };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a";
                            media_type = "text/markdown";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "deleting a resource's vectors takes every point of its chunks \
               and nothing else: another resource's points stay, and so does \
               every annotation's point, those of annotations on the deleted \
               resource too";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-b";
                    motivation = Highlighting;
                    entity_types = [ "Person" ];
                    text = "quoted by ann-2";
                    embedding = [ 3.; 4. ];
                    machine_read = None;
                  };
                Resource_deleted
                  { write = "resourceDeleted"; resource_id = "res-a" };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 3 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-a"; answers = None };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "text/markdown";
                            entity_types = [ "Person" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Place" ] }
                        );
                        ( "ann-2",
                          { resource_id = "res-b"; entity_types = [ "Person" ] }
                        );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-b";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "deleting an annotation's vector takes that one point: the other \
               annotations on its resource stay, and so do the resource's own \
               points";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 4.; 3. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-2";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Annotation_deleted
                  { write = "annotationDeleted"; annotation_id = "ann-1" };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-2",
                          { resource_id = "res-a"; entity_types = [ "Place" ] }
                        );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "deleting a resource's annotations' vectors takes the point of \
               every annotation on that resource, and leaves the resource's \
               own points and the annotations on other resources";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 4.; 3. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-a";
                    motivation = Linking;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-2";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-3";
                    resource_id = "res-b";
                    motivation = Highlighting;
                    entity_types = [ "Person" ];
                    text = "quoted by ann-3";
                    embedding = [ 3.; 4. ];
                    machine_read = None;
                  };
                Annotations_of_resource_deleted
                  {
                    write = "annotationsOfResourceDeleted";
                    resource_id = "res-a";
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-3",
                          { resource_id = "res-b"; entity_types = [ "Person" ] }
                        );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.6;
                          resource_id = "res-b";
                          annotation_id = "ann-3";
                          text = "quoted by ann-3";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-a";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-a";
                          media_type = "text/markdown";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                  };
              ];
          };
          {
            why =
              "deleting what is not there is no failure, and changes nothing";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Resource_deleted
                  { write = "resourceDeleted"; resource_id = "res-b" };
                Annotation_deleted
                  { write = "annotationDeleted"; annotation_id = "ann-2" };
                Annotations_of_resource_deleted
                  {
                    write = "annotationsOfResourceDeleted";
                    resource_id = "res-b";
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a";
                            media_type = "text/markdown";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Place" ] }
                        );
                      ];
                  };
              ];
          };
          {
            why =
              "a filter by entity types keeps a point that has any one of \
               them, and not only a point that has them all; a point with no \
               entity types is never kept by it";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Place"; "Person" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place"; "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place"; "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a filter that leaves entity types out drops a point that has \
               any one of them, and keeps a point that has none";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = Some [ "Place"; "Event" ];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.;
                          resource_id = "res-e";
                          text = "the chunk of e";
                          entity_types = [];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = Some [ "Place" ];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                        {
                          score = 0.;
                          resource_id = "res-e";
                          text = "the chunk of e";
                          entity_types = [];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "an empty list of entity types filters nothing, whether it is of \
               types to keep or of types to leave out: every point is answered";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place"; "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                        {
                          score = 0.;
                          resource_id = "res-e";
                          text = "the chunk of e";
                          entity_types = [];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = Some [];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place"; "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                        {
                          score = 0.;
                          resource_id = "res-e";
                          text = "the chunk of e";
                          entity_types = [];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a filter by resource keeps the points of that resource alone, \
               in a search of either collection";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-b";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-2";
                    embedding = [ 1.; 0. ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = Some "res-a";
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the first chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-a";
                          text = "the second chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = Some "res-a";
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a filter that leaves a resource out drops every point of that \
               resource, in a search of either collection";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-b";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-2";
                    embedding = [ 1.; 0. ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = Some "res-a";
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = None;
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = Some "res-a";
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-b";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a filter by motivation keeps the annotations of that motivation \
               alone";
            writes =
              [
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 0. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-2";
                    resource_id = "res-a";
                    motivation = Linking;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-2";
                    embedding = [ 4.; 3. ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-3";
                    resource_id = "res-b";
                    motivation = Linking;
                    entity_types = [ "Person" ];
                    text = "quoted by ann-3";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = Some Linking;
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-a";
                          annotation_id = "ann-2";
                          text = "quoted by ann-2";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-b";
                          annotation_id = "ann-3";
                          text = "quoted by ann-3";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          motivation = Some Highlighting;
                          entity_types = None;
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "the members of a filter must all hold: a point is answered when \
               it passes every one of them, and a point that passes one and \
               fails another is not";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = Some [ "Person" ];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Place"; "Person" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = Some "res-a";
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place"; "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why = "a score threshold drops every point that scores below it";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = Some 0.75;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = Some 0.5;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place"; "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "the limit keeps the best: of five points, the two that score \
               highest, best first";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 2;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 1;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "the limit counts what the filter left: the best two of the \
               points that pass, and not what passes of the best two";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place"; "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-e";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of e";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-e";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 2;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = Some [ "Place" ];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "with no threshold a search answers every point up to its limit, \
               however poorly it scores, best first: a point at a right angle \
               scores 0, and one that points the opposite way scores -1";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ -1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = -1.;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a search by a resource's own vectors answers the other \
               resources nearest to them, best first: the resource itself is \
               left out, and no annotation's point is searched";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-b";
                    motivation = Highlighting;
                    entity_types = [ "Person" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 0. ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a search by a resource's own vectors is cut to its limit in \
               resources, and not in chunks: a resource with many chunks near \
               the one searched by takes one place of the answer, and the next \
               resource is answered though nine chunks of the first are nearer \
               than its one";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of b";
                          embedding = [ 1e+02; 1. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of b";
                          embedding = [ 1e+02; 2. ];
                        };
                        {
                          index = 2;
                          text = "the third chunk of b";
                          embedding = [ 1e+02; 3. ];
                        };
                        {
                          index = 3;
                          text = "the fourth chunk of b";
                          embedding = [ 1e+02; 4. ];
                        };
                        {
                          index = 4;
                          text = "the fifth chunk of b";
                          embedding = [ 1e+02; 5. ];
                        };
                        {
                          index = 5;
                          text = "the sixth chunk of b";
                          embedding = [ 1e+02; 6. ];
                        };
                        {
                          index = 6;
                          text = "the seventh chunk of b";
                          embedding = [ 1e+02; 7. ];
                        };
                        {
                          index = 7;
                          text = "the eighth chunk of b";
                          embedding = [ 1e+02; 8. ];
                        };
                        {
                          index = 8;
                          text = "the ninth chunk of b";
                          embedding = [ 1e+02; 9. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 5.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 2;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.99995;
                          resource_id = "res-b";
                          text = "the first chunk of b";
                          entity_types = [];
                          machine_read = None;
                        };
                        {
                          score = 0.980581;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [];
                          machine_read = None;
                        };
                      ];
                  };
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 1;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.99995;
                          resource_id = "res-b";
                          text = "the first chunk of b";
                          entity_types = [];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a search by a resource's own vectors answers one result for \
               each resource: a resource found by two of its chunks is \
               answered once, with the score and the text of the chunk that \
               scored best. A search of resources by an embedding answers both \
               chunks";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b that is off the subject";
                          embedding = [ 0.; 1. ];
                        };
                        {
                          index = 1;
                          text = "the chunk of b that is on the subject";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b that is on the subject";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b that is on the subject";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                        {
                          score = 0.;
                          resource_id = "res-b";
                          text = "the chunk of b that is off the subject";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "every chunk of the resource is searched by, and another \
               resource scores as its best match with any one of them, and not \
               as its match with what they average to";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 0.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a search by the vectors of a resource that has none answers \
               nothing";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
              ];
          };
          {
            why =
              "a search by a resource's own vectors takes the filters a search \
               takes: entity types to leave out, and entity types to keep";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Question" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Question" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Article" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of d";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-d";
                    media_type = "text/markdown";
                    entity_types = [ "Article"; "Place" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = None;
                          exclude_entity_types = Some [ "Question" ];
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-c";
                          text = "the chunk of c";
                          entity_types = [ "Article" ];
                          machine_read = None;
                        };
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Article"; "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter =
                      Some
                        {
                          entity_types = Some [ "Place" ];
                          exclude_entity_types = None;
                          resource_id = None;
                          exclude_resource_id = None;
                        };
                    answers =
                      [
                        {
                          score = 0.6;
                          resource_id = "res-d";
                          text = "the chunk of d";
                          entity_types = [ "Article"; "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "a search by a resource's own vectors drops a resource whose \
               best chunk scores below the threshold";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-c";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of c";
                          embedding = [ 1.; 1. ];
                        };
                      ];
                    content_checksum = "checksum-c";
                    media_type = "text/markdown";
                    entity_types = [ "Event" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = Some 0.75;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
              ];
          };
          {
            why =
              "an index made anew holds nothing of what it held: no point of a \
               resource, no point of an annotation, and nothing remembered of \
               a decline. It states the stamp it was given, whole, with each \
               member as it was given";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-b";
                    content_checksum = "checksum-b";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
                Made_anew
                  {
                    write = "madeAnew";
                    stamp =
                      [
                        ( "model",
                          `Assoc
                            [
                              ("provider", `String "a-provider");
                              ("name", `String "a-model");
                            ] );
                        ( "chunking",
                          `Assoc [ ("size", `Int 512); ("overlap", `Int 64) ] );
                        ("reads", `List [ `String "text"; `String "pdf" ]);
                        ("revision", `Int 1);
                      ];
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 0 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Stamps_listed { read = "stampsListed"; answers = [] };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-a"; answers = None };
                Annotation_stamps_listed
                  { read = "annotationStampsListed"; answers = [] };
                Declined_listed { read = "declinedListed"; answers = [] };
                Index_stamp_read
                  {
                    read = "indexStampRead";
                    answers =
                      Some
                        [
                          ( "model",
                            `Assoc
                              [
                                ("provider", `String "a-provider");
                                ("name", `String "a-model");
                              ] );
                          ( "chunking",
                            `Assoc [ ("size", `Int 512); ("overlap", `Int 64) ]
                          );
                          ("reads", `List [ `String "text"; `String "pdf" ]);
                          ("revision", `Int 1);
                        ];
                  };
              ];
          };
          {
            why =
              "what is written to an index after it was made anew is kept, and \
               no write changes the stamp the index states";
            writes =
              [
                Made_anew
                  {
                    write = "madeAnew";
                    stamp =
                      [
                        ( "model",
                          `Assoc
                            [
                              ("provider", `String "a-provider");
                              ("name", `String "a-model");
                            ] );
                        ( "chunking",
                          `Assoc [ ("size", `Int 512); ("overlap", `Int 64) ] );
                        ("reads", `List [ `String "text"; `String "pdf" ]);
                        ("revision", `Int 1);
                      ];
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-b";
                    content_checksum = "checksum-b";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a";
                            media_type = "text/markdown";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Place" ] }
                        );
                      ];
                  };
                Declined_listed
                  {
                    read = "declinedListed";
                    answers =
                      [
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "image/png";
                            reason = "no text was read from the image";
                          } );
                      ];
                  };
                Index_stamp_read
                  {
                    read = "indexStampRead";
                    answers =
                      Some
                        [
                          ( "model",
                            `Assoc
                              [
                                ("provider", `String "a-provider");
                                ("name", `String "a-model");
                              ] );
                          ( "chunking",
                            `Assoc [ ("size", `Int 512); ("overlap", `Int 64) ]
                          );
                          ("reads", `List [ `String "text"; `String "pdf" ]);
                          ("revision", `Int 1);
                        ];
                  };
              ];
          };
          {
            why =
              "an index made anew a second time, with another stamp, holds \
               nothing of what was written between, and states the second \
               stamp alone: no member of the first is left in it";
            writes =
              [
                Made_anew
                  {
                    write = "madeAnew";
                    stamp =
                      [
                        ( "model",
                          `Assoc
                            [
                              ("provider", `String "a-provider");
                              ("name", `String "a-model");
                            ] );
                        ( "chunking",
                          `Assoc [ ("size", `Int 512); ("overlap", `Int 64) ] );
                        ("reads", `List [ `String "text"; `String "pdf" ]);
                        ("revision", `Int 1);
                      ];
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Place" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-b";
                    content_checksum = "checksum-b";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
                Made_anew
                  {
                    write = "madeAnew";
                    stamp =
                      [
                        ( "model",
                          `Assoc
                            [
                              ("provider", `String "a-provider");
                              ("name", `String "another-model");
                            ] );
                        ("chunking", `Assoc [ ("size", `Int 256) ]);
                        ("exact", `Bool true);
                      ];
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 0 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Stamps_listed { read = "stampsListed"; answers = [] };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-a"; answers = None };
                Annotation_stamps_listed
                  { read = "annotationStampsListed"; answers = [] };
                Declined_listed { read = "declinedListed"; answers = [] };
                Index_stamp_read
                  {
                    read = "indexStampRead";
                    answers =
                      Some
                        [
                          ( "model",
                            `Assoc
                              [
                                ("provider", `String "a-provider");
                                ("name", `String "another-model");
                              ] );
                          ("chunking", `Assoc [ ("size", `Int 256) ]);
                          ("exact", `Bool true);
                        ];
                  };
              ];
          };
          {
            why =
              "a resource's stamp states the media type its bytes were read \
               as, as it was given, parameters and all, listed and read. The \
               same bytes put again as another type state the other type";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a";
                    media_type = "text/markdown; charset=utf-8";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b, read as plain text";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/plain";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b, read as markdown";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-a";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-a";
                          media_type = "text/markdown; charset=utf-8";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                  };
                Stamp_read
                  {
                    read = "stampRead";
                    resource_id = "res-b";
                    answers =
                      Some
                        {
                          content_checksum = "checksum-b";
                          media_type = "text/markdown";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                  };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a";
                            media_type = "text/markdown; charset=utf-8";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "text/markdown";
                            entity_types = [ "Person" ];
                            machine_read = None;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "a declined resource has no points: every point of its chunks is \
               taken, it has no stamp, and no search finds it or searches by \
               it. What the index remembers of it is the checksum, the media \
               type and the reason, each as it was given, and it is counted as \
               no point. The point of an annotation on it is as it was, and so \
               are another resource's points";
            writes =
              [
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the first chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                        {
                          index = 1;
                          text = "the second chunk of a";
                          embedding = [ 3.; 4. ];
                        };
                      ];
                    content_checksum = "checksum-a1";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-b";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of b";
                          embedding = [ 4.; 3. ];
                        };
                      ];
                    content_checksum = "checksum-b";
                    media_type = "text/markdown";
                    entity_types = [ "Person" ];
                    machine_read = None;
                  };
                Annotation_put
                  {
                    write = "annotationPut";
                    annotation_id = "ann-1";
                    resource_id = "res-a";
                    motivation = Highlighting;
                    entity_types = [ "Event" ];
                    text = "quoted by ann-1";
                    embedding = [ 1.; 1. ];
                    machine_read = None;
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-a";
                    content_checksum = "checksum-a2";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 2 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.8;
                          resource_id = "res-b";
                          text = "the chunk of b";
                          entity_types = [ "Person" ];
                          machine_read = None;
                        };
                      ];
                  };
                Searched_by_resource
                  {
                    read = "searchedByResource";
                    resource_id = "res-a";
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers = [];
                  };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-a"; answers = None };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-b",
                          {
                            content_checksum = "checksum-b";
                            media_type = "text/markdown";
                            entity_types = [ "Person" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Declined_listed
                  {
                    read = "declinedListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a2";
                            media_type = "image/png";
                            reason = "no text was read from the image";
                          } );
                      ];
                  };
                Annotations_searched
                  {
                    read = "annotationsSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 0.707107;
                          resource_id = "res-a";
                          annotation_id = "ann-1";
                          text = "quoted by ann-1";
                          entity_types = [ "Event" ];
                          machine_read = None;
                        };
                      ];
                  };
                Annotation_stamps_listed
                  {
                    read = "annotationStampsListed";
                    answers =
                      [
                        ( "ann-1",
                          { resource_id = "res-a"; entity_types = [ "Event" ] }
                        );
                      ];
                  };
              ];
          };
          {
            why =
              "a declined resource that is put is remembered no longer, \
               whether it is put with chunks, and so has points again, or with \
               none; one whose points are deleted is remembered no longer \
               either, though it had no point to take; and one declined again \
               is remembered as it was last declined";
            writes =
              [
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-a";
                    content_checksum = "checksum-a1";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-b";
                    content_checksum = "checksum-b";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-c";
                    content_checksum = "checksum-c1";
                    media_type = "application/pdf";
                    reason = "no page of the document gave text";
                  };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-d";
                    content_checksum = "checksum-d1";
                    media_type = "image/png";
                    reason = "no text was read from the image";
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-a";
                    chunks =
                      [
                        {
                          index = 0;
                          text = "the chunk of a";
                          embedding = [ 1.; 0. ];
                        };
                      ];
                    content_checksum = "checksum-a2";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
                Resource_deleted
                  { write = "resourceDeleted"; resource_id = "res-b" };
                Resource_declined
                  {
                    write = "resourceDeclined";
                    resource_id = "res-c";
                    content_checksum = "checksum-c2";
                    media_type = "image/tiff";
                    reason = "no text was read from the image";
                  };
                Resource_put
                  {
                    write = "resourcePut";
                    resource_id = "res-d";
                    chunks = [];
                    content_checksum = "checksum-d2";
                    media_type = "text/markdown";
                    entity_types = [ "Place" ];
                    machine_read = None;
                  };
              ];
            reads =
              [
                Counted { read = "counted"; answers = 1 };
                Resources_searched
                  {
                    read = "resourcesSearched";
                    embedding = [ 1.; 0. ];
                    limit = 10;
                    score_threshold = None;
                    filter = None;
                    answers =
                      [
                        {
                          score = 1.;
                          resource_id = "res-a";
                          text = "the chunk of a";
                          entity_types = [ "Place" ];
                          machine_read = None;
                        };
                      ];
                  };
                Stamps_listed
                  {
                    read = "stampsListed";
                    answers =
                      [
                        ( "res-a",
                          {
                            content_checksum = "checksum-a2";
                            media_type = "text/markdown";
                            entity_types = [ "Place" ];
                            machine_read = None;
                          } );
                      ];
                  };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-c"; answers = None };
                Stamp_read
                  { read = "stampRead"; resource_id = "res-d"; answers = None };
                Declined_listed
                  {
                    read = "declinedListed";
                    answers =
                      [
                        ( "res-c",
                          {
                            content_checksum = "checksum-c2";
                            media_type = "image/tiff";
                            reason = "no text was read from the image";
                          } );
                      ];
                  };
              ];
          };
        ];
    }
