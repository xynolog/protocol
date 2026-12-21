open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Identifiers_link_cases

let v =
  Author.table "identifiers" "link-cases" ~stamp
    {
      comment =
        "A link to a knowledge base, to a resource of one, or to an annotation \
         on a resource: a URI of the scheme `xyno`. It names what it links to, \
         and never acts: it holds no verb, no query and no fragment, and says \
         nothing of where a copy of the knowledge base runs. A knowledge \
         base's is `xyno:` and its DID, whole and as it is spelled \
         (definitions/schemas/components/schemas/kb_did.ml). A resource's is \
         its knowledge base's, then `/resources/` and its id. An annotation's \
         is its resource's, then `/annotations/` and its id. `__system__`, the \
         id that names no resource, is in no link. The first `/` ends the DID, \
         which holds none, so no DID is taken for what follows one, whatever \
         its parts say. Nothing is encoded, and nothing decoded: an escape is \
         the DID's, in the one spelling a DID has, and an id holds none. A \
         reader takes the characters it is given, whole, before anything \
         normalizes them: a URL library may write an escape anew, and what it \
         writes is another text. A link is written with its scheme in lower \
         case, and read with it in any; in all that follows the scheme, case \
         counts. Anything else is refused. `links`: what each of these names \
         is written as `link`, and `link` is read as these; an id the link \
         does not name is null. `spellings`: `spelling` is read as these, and \
         nothing is written so. `refused`: what is read as no link.";
      links =
        [
          {
            why = "a knowledge base's: its DID, whole";
            link = "xyno:did:web:example.org";
            knowledge_base = "did:web:example.org";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "the parts of a domain stay apart by `:`";
            link = "xyno:did:web:xynolog.github.io:kb-template";
            knowledge_base = "did:web:xynolog.github.io:kb-template";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "however many there are";
            link = "xyno:did:web:example.org:group:research";
            knowledge_base = "did:web:example.org:group:research";
            resource_id = None;
            annotation_id = None;
          };
          {
            why =
              "a part may be any word: no `/` precedes this `resources`, so \
               the DID holds it";
            link = "xyno:did:web:example.org:resources";
            knowledge_base = "did:web:example.org:resources";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "and what follows it";
            link = "xyno:did:web:example.org:resources:r1";
            knowledge_base = "did:web:example.org:resources:r1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why =
              "a DID that ends in the words of a resource's link, and is a \
               knowledge base's";
            link = "xyno:did:web:example.org:kb:resources:r1";
            knowledge_base = "did:web:example.org:kb:resources:r1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "or in those of an annotation's";
            link = "xyno:did:web:example.org:resources:r1:annotations:a1";
            knowledge_base = "did:web:example.org:resources:r1:annotations:a1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "after a longer domain too";
            link = "xyno:did:web:example.org:kb:resources:r1:annotations:a1";
            knowledge_base =
              "did:web:example.org:kb:resources:r1:annotations:a1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a host may be any word too";
            link = "xyno:did:web:resources:r1:annotations:a1";
            knowledge_base = "did:web:resources:r1:annotations:a1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a part that is nearly the word";
            link = "xyno:did:web:example.org:resource:r1";
            knowledge_base = "did:web:example.org:resource:r1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "and nearly the other";
            link = "xyno:did:web:example.org:resources:r1:annotation:a1";
            knowledge_base = "did:web:example.org:resources:r1:annotation:a1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "with nothing after it";
            link = "xyno:did:web:example.org:resources:r1:annotations";
            knowledge_base = "did:web:example.org:resources:r1:annotations";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a port is percent-encoded, as did:web writes it";
            link = "xyno:did:web:localhost%3A4000";
            knowledge_base = "did:web:localhost%3A4000";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "before a path too";
            link = "xyno:did:web:localhost%3A4000:demo";
            knowledge_base = "did:web:localhost%3A4000:demo";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a number after a `:` is a part of the path, and no port";
            link = "xyno:did:web:example.org:4000";
            knowledge_base = "did:web:example.org:4000";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a character outside ASCII is percent-encoded, and stays so";
            link = "xyno:did:web:b%C3%BCcher.example:a_b";
            knowledge_base = "did:web:b%C3%BCcher.example:a_b";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "an escaped `/` is a character of its part, and ends no DID";
            link = "xyno:did:web:example.org:a%2Fresources%2Fr1";
            knowledge_base = "did:web:example.org:a%2Fresources%2Fr1";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "an escaped `%` is not unescaped again";
            link = "xyno:did:web:example.org:%2572esearch";
            knowledge_base = "did:web:example.org:%2572esearch";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a part may begin with a dot, or be three";
            link = "xyno:did:web:example.org:.kb:...";
            knowledge_base = "did:web:example.org:.kb:...";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a DID keeps its case, in the host too";
            link = "xyno:did:web:Example.ORG:KB";
            knowledge_base = "did:web:Example.ORG:KB";
            resource_id = None;
            annotation_id = None;
          };
          {
            why =
              "a resource's: its knowledge base's, then `/resources/` and its \
               id";
            link =
              "xyno:did:web:example.org/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:example.org";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with a path";
            link =
              "xyno:did:web:xynolog.github.io:kb-template/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:xynolog.github.io:kb-template";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with a longer path";
            link =
              "xyno:did:web:example.org:group:deep-kb/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:example.org:group:deep-kb";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain that ends in `resources`";
            link =
              "xyno:did:web:example.org:resources/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:example.org:resources";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with a port";
            link =
              "xyno:did:web:localhost%3A4000/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:localhost%3A4000";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with other escapes";
            link =
              "xyno:did:web:b%C3%BCcher.example:a_b/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:b%C3%BCcher.example:a_b";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why = "of a domain with capitals";
            link =
              "xyno:did:web:Example.ORG:KB/resources/5bcd259ab1464cf68a556bbad21f513f";
            knowledge_base = "did:web:Example.ORG:KB";
            resource_id = Some "5bcd259ab1464cf68a556bbad21f513f";
            annotation_id = None;
          };
          {
            why =
              "the resource, where `example.org:kb:resources:r1` is a \
               knowledge base";
            link = "xyno:did:web:example.org:kb/resources/r1";
            knowledge_base = "did:web:example.org:kb";
            resource_id = Some "r1";
            annotation_id = None;
          };
          {
            why =
              "a resource of a knowledge base whose DID ends in the words of a \
               resource's link";
            link = "xyno:did:web:example.org:resources:r1/resources/r2";
            knowledge_base = "did:web:example.org:resources:r1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "after a longer domain";
            link = "xyno:did:web:example.org:kb:resources:r1/resources/r2";
            knowledge_base = "did:web:example.org:kb:resources:r1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "in the words of an annotation's";
            link =
              "xyno:did:web:example.org:resources:r1:annotations:a1/resources/r2";
            knowledge_base = "did:web:example.org:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "after a longer domain";
            link =
              "xyno:did:web:example.org:kb:resources:r1:annotations:a1/resources/r2";
            knowledge_base =
              "did:web:example.org:kb:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = None;
          };
          {
            why = "a resource's id may be the word itself";
            link = "xyno:did:web:example.org/resources/resources";
            knowledge_base = "did:web:example.org";
            resource_id = Some "resources";
            annotation_id = None;
          };
          {
            why = "or 128 characters";
            link =
              "xyno:did:web:example.org/resources/rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr";
            knowledge_base = "did:web:example.org";
            resource_id =
              Some
                "rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr";
            annotation_id = None;
          };
          {
            why =
              "an annotation's: its resource's, then `/annotations/` and its id";
            link = "xyno:did:web:example.org/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:example.org";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "on a resource of a domain with a path";
            link =
              "xyno:did:web:xynolog.github.io:kb-template/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:xynolog.github.io:kb-template";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "of a domain with a longer path";
            link = "xyno:did:web:example.org:kb/resources/r1/annotations/a1";
            knowledge_base = "did:web:example.org:kb";
            resource_id = Some "r1";
            annotation_id = Some "a1";
          };
          {
            why = "of a domain that ends in `resources`";
            link =
              "xyno:did:web:example.org:resources/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:example.org:resources";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "of a domain with a port";
            link =
              "xyno:did:web:localhost%3A4000/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:localhost%3A4000";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why =
              "of a knowledge base whose DID ends in the words of an \
               annotation's link";
            link =
              "xyno:did:web:example.org:resources:r1:annotations:a1/resources/r2/annotations/a2";
            knowledge_base = "did:web:example.org:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
          {
            why = "whatever they name";
            link =
              "xyno:did:web:example.org:resources:r0:annotations:a0/resources/r1/annotations/a_1-B";
            knowledge_base = "did:web:example.org:resources:r0:annotations:a0";
            resource_id = Some "r1";
            annotation_id = Some "a_1-B";
          };
          {
            why = "after a longer domain";
            link =
              "xyno:did:web:example.org:kb:resources:r1:annotations:a1/resources/r2/annotations/a2";
            knowledge_base =
              "did:web:example.org:kb:resources:r1:annotations:a1";
            resource_id = Some "r2";
            annotation_id = Some "a2";
          };
          {
            why = "both ids may be the words themselves";
            link =
              "xyno:did:web:example.org/resources/annotations/annotations/resources";
            knowledge_base = "did:web:example.org";
            resource_id = Some "annotations";
            annotation_id = Some "resources";
          };
        ];
      spellings =
        [
          {
            why = "a scheme is read in any case: a knowledge base's";
            spelling = "XYNO:did:web:example.org:kb";
            knowledge_base = "did:web:example.org:kb";
            resource_id = None;
            annotation_id = None;
          };
          {
            why = "a resource's";
            spelling = "XYNO:did:web:example.org/resources/r1";
            knowledge_base = "did:web:example.org";
            resource_id = Some "r1";
            annotation_id = None;
          };
          {
            why = "an annotation's, the case of the rest kept";
            spelling =
              "XYNO:did:web:Example.ORG:KB/resources/R_1/annotations/a-2";
            knowledge_base = "did:web:Example.ORG:KB";
            resource_id = Some "R_1";
            annotation_id = Some "a-2";
          };
          {
            why = "in capitals and not";
            spelling = "Xyno:did:web:example.org";
            knowledge_base = "did:web:example.org";
            resource_id = None;
            annotation_id = None;
          };
        ];
      refused =
        [
          {
            why = "another scheme's";
            link = "https://example.org/resources/r1";
          };
          {
            why = "a longer scheme that begins the same";
            link = "xynolog:did:web:example.org";
          };
          { why = "a DID by itself is no link"; link = "did:web:example.org" };
          {
            why = "nothing comes before the scheme";
            link = " xyno:did:web:example.org";
          };
          { why = "a link names something"; link = "xyno:" };
          {
            why =
              "a link has no authority: a knowledge base is named by its DID, \
               and by no host";
            link = "xyno://example.org/kb";
          };
          {
            why = "nor one before a resource's path";
            link = "xyno://example.org/kb/resources/r1";
          };
          { why = "nor the DID as one"; link = "xyno://did:web:example.org" };
          { why = "nor an empty one"; link = "xyno:///did:web:example.org" };
          {
            why = "a DID begins with no `/`";
            link = "xyno:/did:web:example.org";
          };
          {
            why =
              "a knowledge base is named by its whole DID, and not by its \
               domain";
            link = "xyno:example.org:kb";
          };
          {
            why = "by did:web, and by no other method";
            link = "xyno:did:key:z6MkExample";
          };
          {
            why = "a DID's own two words are lower case";
            link = "xyno:DID:web:example.org";
          };
          {
            why = "and the method's name is";
            link = "xyno:did:WEB:example.org";
          };
          { why = "a DID has a domain"; link = "xyno:did:web" };
          { why = "and not an empty one"; link = "xyno:did:web:" };
          {
            why = "before a resource's path too";
            link = "xyno:did:web:/resources/r1";
          };
          {
            why = "no part of a domain is empty";
            link = "xyno:did:web:example.org::kb";
          };
          { why = "nor is the first"; link = "xyno:did:web::kb" };
          { why = "nor the last"; link = "xyno:did:web:example.org:" };
          {
            why = "nor the last before a resource's path";
            link = "xyno:did:web:example.org:/resources/r1";
          };
          { why = "no part is `..`"; link = "xyno:did:web:example.org:.." };
          { why = "nor `.`"; link = "xyno:did:web:example.org:.:kb" };
          { why = "nor is the host"; link = "xyno:did:web:../resources/r1" };
          { why = "a DID holds no `~`"; link = "xyno:did:web:example.org:a~b" };
          { why = "nor `@`"; link = "xyno:did:web:someone@example.org" };
          { why = "nor an address in brackets"; link = "xyno:did:web:[::1]" };
          {
            why = "nor a character outside ASCII, which it percent-encodes";
            link = "xyno:did:web:bücher.example/resources/r1";
          };
          {
            why = "an escape's digits are upper case";
            link = "xyno:did:web:localhost%3a4000";
          };
          {
            why = "every one of them";
            link = "xyno:did:web:b%c3%bccher.example";
          };
          {
            why = "a letter is written as itself, and never escaped";
            link = "xyno:did:web:example.org:%72esearch";
          };
          { why = "a digit too"; link = "xyno:did:web:example.org:kb%31" };
          { why = "a `-` too"; link = "xyno:did:web:example.org:my%2Dkb" };
          { why = "a `_` too"; link = "xyno:did:web:example.org:my%5Fkb" };
          { why = "a `.` too"; link = "xyno:did:web:example%2Eorg" };
          {
            why = "so an escape hides no `..`";
            link = "xyno:did:web:example.org:%2E%2E";
          };
          { why = "nor half of one"; link = "xyno:did:web:example.org:%2E." };
          {
            why = "a `~` is in no DID, escaped or not";
            link = "xyno:did:web:example.org:%7E";
          };
          {
            why = "`%` begins two hexadecimal digits";
            link = "xyno:did:web:example.org:%zz";
          };
          { why = "two, and not one"; link = "xyno:did:web:example.org:a%2" };
          {
            why = "and is no character by itself";
            link = "xyno:did:web:example.org:100%/resources/r1";
          };
          {
            why = "a DID with an escaped letter has no resource's link";
            link = "xyno:did:web:example.org:%72esources:r1/resources/r2";
          };
          {
            why = "however many are escaped";
            link = "xyno:did:web:example.org:%72%65sources:r1/resources/r2";
          };
          {
            why = "wherever they are";
            link =
              "xyno:did:web:example.org:%72esources:r1:annotations:a1/resources/r2";
          };
          {
            why = "nor an annotation's";
            link =
              "xyno:did:web:example.org:%72esources:r1:annotations:a1/resources/r2/annotations/a2";
          };
          {
            why = "in a later part";
            link =
              "xyno:did:web:example.org:resources:r1:%61nnotations:a1/resources/r2";
          };
          {
            why = "nor an annotation's there";
            link =
              "xyno:did:web:example.org:resources:r1:%61nnotations:a1/resources/r2/annotations/a2";
          };
          {
            why = "with more of it escaped";
            link =
              "xyno:did:web:example.org:resources:r1:%61%6Enotations:a1/resources/r2";
          };
          {
            why = "nor an annotation's of that";
            link =
              "xyno:did:web:example.org:resources:r1:%61%6Enotations:a1/resources/r2/annotations/a2";
          };
          {
            why =
              "a `/` ends the DID, and only `/resources/` and an id follow it";
            link = "xyno:did:web:example.org/";
          };
          {
            why = "a domain's parts are kept apart by `:`, and not by `/`";
            link = "xyno:did:web:example.org/kb";
          };
          {
            why = "before a resource's path too";
            link = "xyno:did:web:example.org/kb/resources/r1";
          };
          {
            why = "the word is `resources`";
            link = "xyno:did:web:example.org/resource/r1";
          };
          {
            why = "in lower case";
            link = "xyno:did:web:example.org/Resources/r1";
          };
          {
            why = "and not escaped";
            link = "xyno:did:web:example.org/%72esources/r1";
          };
          {
            why = "and not by itself";
            link = "xyno:did:web:example.org/resources";
          };
          {
            why = "an id names something";
            link = "xyno:did:web:example.org/resources/";
          };
          {
            why = "no step is empty";
            link = "xyno:did:web:example.org//resources/r1";
          };
          {
            why = "before the id either";
            link = "xyno:did:web:example.org/resources//r1";
          };
          {
            why = "none goes up";
            link = "xyno:did:web:example.org/../resources/r1";
          };
          {
            why = "nor stays";
            link = "xyno:did:web:example.org/./resources/r1";
          };
          {
            why =
              "nothing follows a resource's id but `/annotations/` and an id";
            link = "xyno:did:web:example.org/resources/r1/";
          };
          {
            why = "nor another resource's";
            link = "xyno:did:web:example.org/resources/r1/resources/r2";
          };
          {
            why = "`__system__` is the id that names no resource";
            link = "xyno:did:web:example.org/resources/__system__";
          };
          {
            why = "and nothing is annotated there";
            link =
              "xyno:did:web:example.org/resources/__system__/annotations/a1";
          };
          {
            why = "a resource's id holds no `.`";
            link = "xyno:did:web:example.org/resources/a.json";
          };
          {
            why = "nor is it `..`";
            link = "xyno:did:web:example.org/resources/..";
          };
          {
            why = "and it holds no escape";
            link = "xyno:did:web:example.org/resources/r%31";
          };
          {
            why = "not of a character it may not hold either";
            link = "xyno:did:web:example.org/resources/a%2Fb";
          };
          {
            why = "and at most 128 characters";
            link =
              "xyno:did:web:example.org/resources/rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr";
          };
          {
            why = "an annotation is of a resource, and not of a knowledge base";
            link = "xyno:did:web:example.org/annotations/a1";
          };
          {
            why = "the word is `annotations`";
            link = "xyno:did:web:example.org/resources/r1/annotation/a1";
          };
          {
            why = "in lower case";
            link = "xyno:did:web:example.org/resources/r1/Annotations/a1";
          };
          {
            why = "and not escaped";
            link = "xyno:did:web:example.org/resources/r1/%61nnotations/a1";
          };
          {
            why =
              "a resource's annotations are named one by one, and not together";
            link = "xyno:did:web:example.org/resources/r1/annotations";
          };
          {
            why = "an annotation's id names something";
            link = "xyno:did:web:example.org/resources/r1/annotations/";
          };
          {
            why = "no step is empty before it";
            link = "xyno:did:web:example.org/resources/r1/annotations//a1";
          };
          {
            why = "it holds no `.`";
            link = "xyno:did:web:example.org/resources/r1/annotations/a.1";
          };
          {
            why = "nor any escape";
            link = "xyno:did:web:example.org/resources/r1/annotations/a%2D1";
          };
          {
            why = "it is on a resource whose id is one";
            link = "xyno:did:web:example.org/resources/r.1/annotations/a1";
          };
          {
            why = "nothing follows it";
            link = "xyno:did:web:example.org/resources/r1/annotations/a1/";
          };
          {
            why = "and it is at most 128 characters";
            link =
              "xyno:did:web:example.org/resources/r1/annotations/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
          };
          {
            why = "a link only names: it has no query";
            link = "xyno:did:web:example.org?edit";
          };
          { why = "nor an empty one"; link = "xyno:did:web:example.org?" };
          {
            why = "a resource's has none";
            link = "xyno:did:web:example.org/resources/r1?verb=delete";
          };
          {
            why = "nor an empty one";
            link = "xyno:did:web:example.org/resources/r1?";
          };
          {
            why = "an annotation's has none";
            link = "xyno:did:web:example.org/resources/r1/annotations/a1?select";
          };
          {
            why = "nor an empty one";
            link = "xyno:did:web:example.org/resources/r1/annotations/a1?";
          };
          {
            why = "a link has no fragment";
            link = "xyno:did:web:example.org#r1";
          };
          { why = "nor an empty one"; link = "xyno:did:web:example.org#" };
          {
            why = "a resource's has none";
            link = "xyno:did:web:example.org/resources/r1#a1";
          };
          {
            why = "nor an empty one";
            link = "xyno:did:web:example.org/resources/r1#";
          };
          {
            why = "an annotation's has none";
            link = "xyno:did:web:example.org/resources/r1/annotations/a1#a2";
          };
          {
            why = "nor an empty one";
            link = "xyno:did:web:example.org/resources/r1/annotations/a1#";
          };
          {
            why = "a link holds no white space";
            link = "xyno:did:web:example.org/resources/r 1";
          };
          { why = "in its DID either"; link = "xyno:did:web:example.org:a b" };
          {
            why = "a line end is white space too";
            link = "xyno:did:web:example.org/resources/r1\n";
          };
        ];
    }
