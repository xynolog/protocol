open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Identifiers_link_cases

let v =
  Author.table "identifiers" "link-cases" ~stamp
    {
      comment =
        "A link to a knowledge base, to a resource of one, or to an annotation \
         on a resource. It names what it links to, and never acts: it holds no \
         verb, no query and no fragment. A knowledge base's is `xynolog://` \
         and the domain of its did:web, with each `:` written `/`: the address \
         its tokens carry (definitions/tables/kb_identity/cases.ml), under \
         another scheme. A resource's is its knowledge base's, then \
         `/resources/` and its id. An annotation's is its resource's, then \
         `/annotations/` and its id. Nothing is encoded, and nothing decoded: \
         a did:web holds only what a host and a path may, and an id is one \
         segment. A link is read from its end. One whose path ends in \
         `/resources/`, a segment, `/annotations/` and a segment is an \
         annotation's; one whose path ends in `/resources/` and a segment is a \
         resource's; any other is a knowledge base's, and the host is no \
         segment of the path. What is read is written again, and must be the \
         link it was read from, but for the case of the scheme. Anything else \
         is refused. So no link names by itself a knowledge base whose own \
         would be read as a resource's or an annotation's, with the two words \
         compared after percent-decoding; its resources and their annotations \
         have links. And none names a knowledge base whose did is no did:web, \
         or anything in it: a did:web's domain is parts that `:` separates, \
         each of letters, digits, `.`, `-`, `_` and `%` with two hex digits, \
         and none empty, `.` or `..`, however it is spelled. `links`: what \
         each of these names is written as `link`, and `link` is read as \
         these; an id the link does not name is null. `spellings`: `spelling` \
         is read as these, and nothing is written so. `unwritable`: the \
         knowledge bases no link names, with why. `refused`: what is read as \
         no link.";
      links =
        [
          {
            why = "a knowledge base's: its domain";
            link = "xynolog://example.org";
            knowledge_base = "did:web:example.org";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "each `:` of the domain is a `/`";
            link = "xynolog://xynolog.github.io/kb-template";
            knowledge_base = "did:web:xynolog.github.io:kb-template";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a path that is `resources` alone has no id after it";
            link = "xynolog://example.org/resources";
            knowledge_base = "did:web:example.org:resources";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "`resource` is not `resources`";
            link = "xynolog://example.org/resource/r1";
            knowledge_base = "did:web:example.org:resource:r1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why =
              "the host is no segment of the path, so this `resources` is a \
               domain's";
            link = "xynolog://resources/r1/annotations/a1";
            knowledge_base = "did:web:resources:r1:annotations:a1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "`annotation` is not `annotations`";
            link = "xynolog://example.org/resources/r1/annotation/a1";
            knowledge_base = "did:web:example.org:resources:r1:annotation:a1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why =
              "read from its end, `annotations` with no id after it ends no \
               annotation's link";
            link = "xynolog://example.org/resources/r1/annotations";
            knowledge_base = "did:web:example.org:resources:r1:annotations";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a port stays as did:web writes it";
            link = "xynolog://localhost%3A4000";
            knowledge_base = "did:web:localhost%3A4000";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "so does every other escape";
            link = "xynolog://b%C3%BCcher.example/a_b";
            knowledge_base = "did:web:b%C3%BCcher.example:a_b";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a did keeps its case, in the host too";
            link = "xynolog://Example.ORG/KB";
            knowledge_base = "did:web:Example.ORG:KB";
            resource_id = None;
            annotation_id = None;
          };
          {
            why =
              "a resource's: its knowledge base's, then `/resources/` and its \
               id";
            link =
              "xynolog://example.org/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:example.org";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with a path";
            link =
              "xynolog://xynolog.github.io/kb-template/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:xynolog.github.io:kb-template";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with a longer path";
            link =
              "xynolog://example.org/group/deep-kb/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:example.org:group:deep-kb";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why =
              "the last `resources` is the link's, and the one before it the \
               domain's";
            link =
              "xynolog://example.org/resources/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:example.org:resources";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with a port";
            link =
              "xynolog://localhost%3A4000/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:localhost%3A4000";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with other escapes";
            link =
              "xynolog://b%C3%BCcher.example/a_b/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:b%C3%BCcher.example:a_b";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with capitals";
            link =
              "xynolog://Example.ORG/KB/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:Example.ORG:KB";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why =
              "an annotation's: its resource's, then `/annotations/` and its id";
            link = "xynolog://example.org/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:example.org";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "on a resource of a domain with a path";
            link =
              "xynolog://xynolog.github.io/kb-template/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:xynolog.github.io:kb-template";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "the last `resources` is the link's here too";
            link =
              "xynolog://example.org/resources/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:example.org:resources";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "on a resource of a domain with a port";
            link = "xynolog://localhost%3A4000/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:localhost%3A4000";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why =
              "a resource of a knowledge base whose own link would read as a \
               resource's";
            link = "xynolog://example.org/resources/r1/resources/r2";
            knowledge_base = "did:web:example.org:resources:r1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "and of one with a longer path";
            link = "xynolog://example.org/kb/resources/r1/resources/r2";
            knowledge_base = "did:web:example.org:kb:resources:r1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "an escaped `resources` of the domain's stays escaped";
            link = "xynolog://example.org/%72esources/r1/resources/r2";
            knowledge_base = "did:web:example.org:%72esources:r1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "however much of it is";
            link = "xynolog://example.org/%72%65sources/r1/resources/r2";
            knowledge_base = "did:web:example.org:%72%65sources:r1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why =
              "a resource of a knowledge base whose own link would read as an \
               annotation's";
            link =
              "xynolog://example.org/resources/r1/annotations/a1/resources/r2";
            knowledge_base = "did:web:example.org:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "an annotation of one";
            link =
              "xynolog://example.org/resources/r1/annotations/a1/resources/r2/annotations/a2";
            knowledge_base = "did:web:example.org:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
          {
            why =
              "the last of each word is the link's, whatever the domain's path \
               ends in";
            link =
              "xynolog://example.org/resources/r0/annotations/a0/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:example.org:resources:r0:annotations:a0";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "a resource of one with a longer path";
            link =
              "xynolog://example.org/kb/resources/r1/annotations/a1/resources/r2";
            knowledge_base =
              "did:web:example.org:kb:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "an annotation of one with a longer path";
            link =
              "xynolog://example.org/kb/resources/r1/annotations/a1/resources/r2/annotations/a2";
            knowledge_base =
              "did:web:example.org:kb:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
          {
            why = "a resource of one that escapes `resources`";
            link =
              "xynolog://example.org/%72esources/r1/annotations/a1/resources/r2";
            knowledge_base = "did:web:example.org:%72esources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "an annotation of one that escapes `resources`";
            link =
              "xynolog://example.org/%72esources/r1/annotations/a1/resources/r2/annotations/a2";
            knowledge_base = "did:web:example.org:%72esources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
          {
            why = "a resource of one that escapes `annotations`";
            link =
              "xynolog://example.org/resources/r1/%61nnotations/a1/resources/r2";
            knowledge_base = "did:web:example.org:resources:r1:%61nnotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "an annotation of one that escapes `annotations`";
            link =
              "xynolog://example.org/resources/r1/%61nnotations/a1/resources/r2/annotations/a2";
            knowledge_base = "did:web:example.org:resources:r1:%61nnotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
          {
            why = "a resource of one that escapes more of it";
            link =
              "xynolog://example.org/resources/r1/%61%6Enotations/a1/resources/r2";
            knowledge_base =
              "did:web:example.org:resources:r1:%61%6Enotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "an annotation of one that escapes more of it";
            link =
              "xynolog://example.org/resources/r1/%61%6Enotations/a1/resources/r2/annotations/a2";
            knowledge_base =
              "did:web:example.org:resources:r1:%61%6Enotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
        ];
      spellings =
        [
          {
            why = "a scheme is read in any case: a knowledge base's";
            spelling = "XYNOLOG://example.org/kb";
            knowledge_base = "did:web:example.org:kb";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a resource's";
            spelling = "XYNOLOG://example.org/resources/r1";
            knowledge_base = "did:web:example.org";
            resource_id = Some "r1";
            annotation_id = None;
          };
          {
            why = "an annotation's";
            spelling = "XYNOLOG://example.org/resources/r1/annotations/a1";
            knowledge_base = "did:web:example.org";
            resource_id = Some "r1";
            annotation_id = Some "a1";
          };
          {
            why = "in capitals and not";
            spelling = "Xynolog://example.org";
            knowledge_base = "did:web:example.org";
            resource_id = None;
            annotation_id = None;
          };
        ];
      unwritable =
        [
          {
            why = "its own link would end in `/resources/` and a part";
            knowledge_base = "did:web:example.org:resources:r1";
            reason = Reads_as_resource;
          };
          {
            why = "after a longer path too";
            knowledge_base = "did:web:example.org:kb:resources:r1";
            reason = Reads_as_resource;
          };
          {
            why = "an escaped `resources` spells the same segment";
            knowledge_base = "did:web:example.org:%72esources:r1";
            reason = Reads_as_resource;
          };
          {
            why = "however much of it is escaped";
            knowledge_base = "did:web:example.org:%72%65sources:r1";
            reason = Reads_as_resource;
          };
          {
            why =
              "its own link would end in `/resources/`, a part, \
               `/annotations/` and a part";
            knowledge_base = "did:web:example.org:resources:r1:annotations:a1";
            reason = Reads_as_annotation;
          };
          {
            why = "after a longer path too";
            knowledge_base =
              "did:web:example.org:kb:resources:r1:annotations:a1";
            reason = Reads_as_annotation;
          };
          {
            why = "with `resources` escaped";
            knowledge_base = "did:web:example.org:%72esources:r1:annotations:a1";
            reason = Reads_as_annotation;
          };
          {
            why = "with `annotations` escaped";
            knowledge_base = "did:web:example.org:resources:r1:%61nnotations:a1";
            reason = Reads_as_annotation;
          };
          {
            why = "with more of it escaped";
            knowledge_base =
              "did:web:example.org:resources:r1:%61%6Enotations:a1";
            reason = Reads_as_annotation;
          };
          {
            why = "a did has no path, query or fragment";
            knowledge_base = "did:web:a/b?c#d";
            reason = Not_did_web;
          };
          {
            why = "a character outside ASCII is escaped in a did";
            knowledge_base = "did:web:bücher.example";
            reason = Not_did_web;
          };
          {
            why = "an empty part is an empty segment";
            knowledge_base = "did:web:example.org::kb";
            reason = Not_did_web;
          };
          {
            why = "at the end too";
            knowledge_base = "did:web:example.org:";
            reason = Not_did_web;
          };
          {
            why = "and an empty host";
            knowledge_base = "did:web::";
            reason = Not_did_web;
          };
          {
            why = "`%` begins two hex digits";
            knowledge_base = "did:web:a%zz";
            reason = Not_did_web;
          };
          {
            why = "two, not one";
            knowledge_base = "did:web:a%2";
            reason = Not_did_web;
          };
          {
            why = "a host with a user before it is no did's";
            knowledge_base = "did:web:a@b";
            reason = Not_did_web;
          };
          {
            why = "nor is an address in brackets";
            knowledge_base = "did:web:[::1]";
            reason = Not_did_web;
          };
          {
            why = "a URL may hold `~`, and a did may not";
            knowledge_base = "did:web:a~b";
            reason = Not_did_web;
          };
          {
            why = "a path takes `..` as a step up, and not a name";
            knowledge_base = "did:web:example.org:..";
            reason = Not_did_web;
          };
          {
            why = "and `.` as no step";
            knowledge_base = "did:web:example.org:.";
            reason = Not_did_web;
          };
          {
            why = "in any spelling";
            knowledge_base = "did:web:example.org:%2e%2E";
            reason = Not_did_web;
          };
          {
            why = "as a host too";
            knowledge_base = "did:web:..";
            reason = Not_did_web;
          };
        ];
      refused =
        [
          {
            why = "another scheme's";
            link = "https://example.org/resources/r1";
          };
          {
            why = "a did is written as a host and a path, and not whole";
            link = "xynolog://kb/did:web:example.org/resources/r1";
          };
          {
            why = "a link has a host";
            link = "xynolog:example.org/resources/r1";
          };
          { why = "and not an empty one"; link = "xynolog:///resources/r1" };
          { why = "a link names something"; link = "xynolog://" };
          {
            why = "a `/` after a host is an empty segment";
            link = "xynolog://example.org/";
          };
          {
            why = "and after a knowledge base's path";
            link = "xynolog://example.org/kb/";
          };
          {
            why = "a link only names: it has no query";
            link = "xynolog://example.org/kb?open";
          };
          { why = "and no fragment"; link = "xynolog://example.org/kb#a1" };
          {
            why =
              "an escaped `resources` is the domain's, and no link names by \
               itself a knowledge base with this one";
            link = "xynolog://example.org/%72esources/r1";
          };
          {
            why = "an id names something";
            link = "xynolog://example.org/resources/";
          };
          {
            why =
              "nothing follows a resource's id but `/annotations/` and an id";
            link = "xynolog://example.org/resources/r1/";
          };
          {
            why = "no segment is empty";
            link = "xynolog://example.org//resources/r1";
          };
          {
            why = "within the path too";
            link = "xynolog://example.org/a//b/resources/r1";
          };
          {
            why = "a `..` is a step, and not a name";
            link = "xynolog://example.org/../resources/r1";
          };
          {
            why = "and so is a `.`";
            link = "xynolog://example.org/./resources/r1";
          };
          {
            why = "in any spelling";
            link = "xynolog://example.org/%2E%2E/resources/r1";
          };
          { why = "as a host too"; link = "xynolog://../resources/r1" };
          {
            why = "an address in brackets is no did:web's host";
            link = "xynolog://[::1]/resources/r1";
          };
          {
            why =
              "a character outside ASCII is escaped in a did, and so in its \
               link";
            link = "xynolog://bücher.example/resources/r1";
          };
          {
            why = "a did holds no `@`";
            link = "xynolog://example.org/a@b/resources/r1";
          };
          {
            why = "a port is written `%3A`, as did:web writes it";
            link = "xynolog://example.org:4000/resources/r1";
          };
          {
            why = "an empty port is still one";
            link = "xynolog://example.org:/resources/r1";
          };
          {
            why = "a link names no user";
            link = "xynolog://someone@example.org/resources/r1";
          };
          {
            why = "nor an empty one";
            link = "xynolog://@example.org/resources/r1";
          };
          {
            why = "a resource's link has no query";
            link = "xynolog://example.org/resources/r1?verb=delete";
          };
          {
            why = "nor an empty one";
            link = "xynolog://example.org/resources/r1?";
          };
          {
            why = "a resource's link has no fragment";
            link = "xynolog://example.org/resources/r1#a1";
          };
          {
            why = "nor an empty one";
            link = "xynolog://example.org/resources/r1#";
          };
          {
            why =
              "what follows `/resources/` is a resource's id, which holds no \
               `.`";
            link = "xynolog://example.org/resources/a.json";
          };
          {
            why = "and nothing escaped";
            link = "xynolog://example.org/resources/a%2Db";
          };
          {
            why = "and is no step";
            link = "xynolog://example.org/resources/..";
          };
          {
            why = "an annotation's id names something";
            link = "xynolog://example.org/resources/r1/annotations/";
          };
          {
            why = "and holds no `.`";
            link = "xynolog://example.org/resources/r1/annotations/a.1";
          };
          {
            why = "and nothing escaped";
            link = "xynolog://example.org/resources/r1/annotations/a%2D1";
          };
          {
            why = "and follows a resource's";
            link = "xynolog://example.org/resources/r.1/annotations/a1";
          };
          {
            why = "nothing follows an annotation's id";
            link = "xynolog://example.org/resources/r1/annotations/a1/";
          };
          {
            why = "an annotation's link has no query, not an empty one";
            link = "xynolog://example.org/resources/r1/annotations/a1?";
          };
          {
            why = "nor one that says something";
            link = "xynolog://example.org/resources/r1/annotations/a1?select";
          };
          {
            why = "and no fragment, not an empty one";
            link = "xynolog://example.org/resources/r1/annotations/a1#";
          };
          {
            why = "nor one that says something";
            link = "xynolog://example.org/resources/r1/annotations/a1#a2";
          };
          {
            why =
              "an escaped `annotations` is the domain's, and no link names by \
               itself a knowledge base with this one";
            link = "xynolog://example.org/resources/r1/%61nnotations/a1";
          };
          {
            why = "and so with an escaped `resources`";
            link = "xynolog://example.org/%72esources/r1/annotations/a1";
          };
          {
            why = "no segment is empty before an annotation's id";
            link = "xynolog://example.org/resources/r1/annotations//a1";
          };
          {
            why = "a link holds no white space";
            link = "xynolog://example.org/resources/r 1";
          };
          {
            why = "a line end is white space too";
            link = "xynolog://example.org/resources/r1\n";
          };
        ];
    }
