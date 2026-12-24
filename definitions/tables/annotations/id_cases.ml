open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Annotations_id_cases

let v =
  Author.table "annotations" "id-cases" ~stamp
    {
      comment =
        "The id of an annotation a worker makes, as every implementation must \
         derive it. The id is not minted: it is worked out from what the \
         annotation is, so a worker that makes the same annotation again (a \
         job retried, a unit resumed, another worker taking the job over) \
         gives it the same id, and writing it a second time changes nothing. \
         Two workers that derive it differently write every annotation twice. \
         The rule is the annotation builders' own \
         (definitions/tables/annotations/builder_cases.ml): `annotationOfSpan` \
         and `annotationOfResource` derive the id of what they build, and no \
         SDK exports a function for it. Each SDK runs every case against the \
         derivation its builders use, and fails on a difference. READING A \
         CASE. `resourceId`, `motivation`, `anchor` and, when the annotation \
         has one, `body` are what the annotation is, and `id` is its id; a \
         case that states `refused` in place of an id is an annotation that is \
         not built, and has none. The `anchor` is a string saying where on the \
         resource the annotation is; how a builder makes one is stated in \
         definitions/tables/annotations/builder_cases.ml (the offsets in it \
         count Unicode code points), and here it is taken as given. An \
         annotation of a resource as a whole is nowhere on it, and its anchor \
         is the empty string. Nothing else goes into an id: not when the \
         annotation was made, not what made it, not the job it was made for. \
         THE RULE. Write what the annotation is as one JSON object with the \
         members `anchor`, `body`, `motivation` and `resourceId`, `body` being \
         left out when the annotation has none, in this canonical form. There \
         is no white space between tokens. An object is its members in the \
         order of their names by code point (so `@` before the capital \
         letters, and those before the small ones), at every depth, each \
         member its name, a colon and its value, with commas between members. \
         An array is its items in the order they have, with commas between. \
         `true`, `false` and `null` are those words, and a whole number is its \
         decimal digits, with a minus sign before them if it is below zero. A \
         string is written between double quotes, and inside them a double \
         quote is written \\\" and a backslash \\\\; the characters U+0008, \
         U+0009, U+000A, U+000C and U+000D are written \\b, \\t, \\n, \\f and \
         \\r; every other character below U+0020 is written \\u and its four \
         hexadecimal digits, the letters of them in lower case; and every \
         other character is written as itself: a slash is not escaped, U+007F \
         is not, and no character outside ASCII is. Take the SHA-256 of that \
         text's UTF-8 bytes, write its 32 bytes in base64url (RFC 4648 section \
         5, where the last two digits are `-` and `_`), and the id is the \
         first 21 characters of that. WORKED: the canonical text of the first \
         case is {\"anchor\":\"0:12:Ada \
         Lovelace\",\"motivation\":\"highlighting\",\"resourceId\":\"res-1\"} \
         and the base64url of its SHA-256 is \
         8yQdnrBndVZasyRD7ORRXpeXVjZd6Y8rxRKmTzfUhSg, of which the id is the \
         first 21 characters. The id is no number: it is text, the first 21 \
         characters of base64url. The numbers this rule speaks of are those a \
         body holds. The bodies an annotation has carry no number that is not \
         whole, and no case states one. A WHOLE NUMBER PAST 2^53. A whole \
         number a body holds is taken at its exact value, as it is written, \
         and never as the double nearest it: `9007199254740993`, \
         `9007199254740993.0` and `9.007199254740993e15` are one number, which \
         no double holds. One whose magnitude is past 2^53 (9007199254740992) \
         is refused, whether or not a double holds it (`9007199254740994`, \
         2^63 and `1e21` are refused too): the annotation is not built, and no \
         id is derived. One from -2^53 to 2^53 is written as its digits, \
         however it is written (`9007199254740992.0` is `9007199254740992`). A \
         runner reads each case's body with each whole number at the exact \
         value its text states (contract/TRANSPORT-CONTRACT.md, the number \
         rule). The order of names by code point is also their order by UTF-8 \
         byte, and it is not their order by UTF-16 code unit: a name with a \
         character outside the Basic Multilingual Plane comes after one with a \
         character from U+E000 to U+FFFF, where a comparison of UTF-16 units \
         puts it before, and one case has two such names. A character outside \
         that plane, which two cases have in a value, is one character: \
         written as itself, and four bytes of UTF-8. Add a case here before \
         changing an implementation.";
      cases =
        [
          Derived
            {
              why =
                "an annotation with no body, a highlight: three members go \
                 into its id";
              resource_id = "res-1";
              motivation = Highlighting;
              anchor = "0:12:Ada Lovelace";
              body = None;
              id = "8yQdnrBndVZasyRD7ORRX";
            };
          Derived
            {
              why =
                "an annotation with a body, a comment: the body goes in whole, \
                 its members ordered by name (format, purpose, type, value)";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "an author");
                           ("purpose", `String "commenting");
                           ("format", `String "text/plain");
                         ];
                     ]);
              id = "oQDVZSYutxZJn11upX1Bi";
            };
          Derived
            {
              why =
                "the same body with its members written in another order is \
                 the same annotation, and has the same id";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("format", `String "text/plain");
                           ("value", `String "an author");
                           ("type", `String "TextualBody");
                           ("purpose", `String "commenting");
                         ];
                     ]);
              id = "oQDVZSYutxZJn11upX1Bi";
            };
          Derived
            {
              why =
                "another comment on the same span is another annotation: they \
                 differ by their bodies alone";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "a mathematician");
                           ("purpose", `String "commenting");
                           ("format", `String "text/plain");
                         ];
                     ]);
              id = "UJ1Yz_vXoqeLLcMgNezg2";
            };
          Derived
            {
              why =
                "the same span and the same body under another motivation are \
                 another annotation";
              resource_id = "res-1";
              motivation = Assessing;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "an author");
                           ("purpose", `String "commenting");
                           ("format", `String "text/plain");
                         ];
                     ]);
              id = "uOJciMhD-aOC3rbDvwF1y";
            };
          Derived
            {
              why = "the same span of another resource is another annotation";
              resource_id = "res-2";
              motivation = Highlighting;
              anchor = "0:12:Ada Lovelace";
              body = None;
              id = "BkQwb1GB6qRjTRR5u6Ctr";
            };
          Derived
            {
              why =
                "another span of the same resource is another annotation; and \
                 an id may begin with `-`, the base64url digit that plain \
                 base64 writes `+`";
              resource_id = "res-1";
              motivation = Highlighting;
              anchor = "13:18:wrote";
              body = None;
              id = "-w7fftCFfzxXMMlUsSu4A";
            };
          Derived
            {
              why =
                "the same offsets over other words are another annotation: the \
                 words are in the anchor, so a resource whose text has changed \
                 does not keep the id";
              resource_id = "res-1";
              motivation = Highlighting;
              anchor = "0:12:Grace Hopper";
              body = None;
              id = "7TqAQYZUPZZ1QxanaAQko";
            };
          Derived
            {
              why =
                "a body that is one object, a link to another resource; and an \
                 id may end with `_`, the base64url digit that plain base64 \
                 writes `/`";
              resource_id = "res-1";
              motivation = Linking;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "SpecificResource");
                       ("source", `String "res-2");
                       ("purpose", `String "linking");
                     ]);
              id = "UT5aqFrOu4jBoarVpgXH_";
            };
          Derived
            {
              why =
                "the same body as a list of one is not the same: a list is \
                 written as a list";
              resource_id = "res-1";
              motivation = Linking;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "SpecificResource");
                           ("source", `String "res-2");
                           ("purpose", `String "linking");
                         ];
                     ]);
              id = "sVEMYHBABNhlSkCzr2RAi";
            };
          Derived
            {
              why =
                "a body that names a passage of what it links to, as a \
                 citation's does: its `selector` goes into the id with the \
                 rest of the body, so citations of two passages of one \
                 resource are two annotations";
              resource_id = "res-1";
              motivation = Linking;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "SpecificResource");
                       ("source", `String "res-2");
                       ("purpose", `String "linking");
                       ( "selector",
                         `List
                           [
                             `Assoc
                               [
                                 ("type", `String "TextPositionSelector");
                                 ("start", `Int 7);
                                 ("end", `Int 22);
                               ];
                             `Assoc
                               [
                                 ("type", `String "TextQuoteSelector");
                                 ("exact", `String "Charles Babbage");
                                 ("prefix", `String "It was ");
                                 ("suffix", `String " who designed it");
                               ];
                           ] );
                     ]);
              id = "xILrdVZF6c4I9c5WI6O-H";
            };
          Derived
            {
              why =
                "a tag's two bodies, its category and its schema, in the order \
                 they have";
              resource_id = "res-1";
              motivation = Tagging;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "Person");
                           ("purpose", `String "tagging");
                         ];
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "people-v1");
                           ("purpose", `String "classifying");
                         ];
                     ]);
              id = "UbT9OcbClBRLtrEK6ToM-";
            };
          Derived
            {
              why =
                "the order of a list is kept, unlike the order of an object's \
                 members: the same two bodies the other way round have another \
                 id";
              resource_id = "res-1";
              motivation = Tagging;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "people-v1");
                           ("purpose", `String "classifying");
                         ];
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "Person");
                           ("purpose", `String "tagging");
                         ];
                     ]);
              id = "wcLvHzEjwN5OI5PRriWGe";
            };
          Derived
            {
              why =
                "what is escaped in a string and what is not: the double \
                 quotes, the backslash, the line break and the tab are; U+0001 \
                 and U+001F are, as \\u0001 and \\u001f; the slash and U+007F \
                 are written as themselves";
              resource_id = "res-1";
              motivation = Highlighting;
              anchor = "4:24:say \"a\\b\"\n\tor/not\x01\x1f\x7f";
              body = None;
              id = "QQ0pHyP1zF61DaG1WgyWj";
            };
          Derived
            {
              why =
                "the other three characters with a short escape: backspace, \
                 form feed and carriage return";
              resource_id = "res-1";
              motivation = Highlighting;
              anchor = "0:3:\x08\x0c\r";
              body = None;
              id = "vDpJvbu91ekm2YqnKHewI";
            };
          Derived
            {
              why =
                "characters outside ASCII are written as themselves and hashed \
                 as their UTF-8 bytes, never as \\u escapes: an accented \
                 letter, two ideographs, an em dash and curly quotation marks";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:4:café";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "世界 — “monde”");
                         ];
                     ]);
              id = "x34YfjqVWVhx71aGiu9te";
            };
          Derived
            {
              why =
                "a body is any JSON, and the form holds at every depth: names \
                 are ordered by code point (`@language`, `Value`, `detail`, \
                 `type`, `value`), an object inside an object is ordered too \
                 (`a` before `b`), and a number, `true`, `false` and `null` \
                 are written as JSON writes them";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "TextualBody");
                       ("value", `String "seven");
                       ( "detail",
                         `Assoc
                           [
                             ("b", `Int (-1));
                             ("a", `List [ `Bool true; `Null; `Bool false ]);
                           ] );
                       ("Value", `Int 7);
                       ("@language", `String "en");
                     ]);
              id = "tRarqce6wzogJIm2zALL7";
            };
          Derived
            {
              why =
                "a span after a character outside the Basic Multilingual \
                 Plane: the offsets in its anchor count code points (2 and 14, \
                 where a count of UTF-16 code units would say 3 and 15), and a \
                 worker that counts otherwise gives the annotation another id";
              resource_id = "res-1";
              motivation = Highlighting;
              anchor = "2:14:Ada Lovelace";
              body = None;
              id = "KxmaWULQ3qhFn7N21Bk5r";
            };
          Derived
            {
              why =
                "a character outside the plane is one character, written as \
                 itself and hashed as its four UTF-8 bytes, never as two \\u \
                 escapes: two mathematical letters in the anchor and an emoji \
                 in the body";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "7:9:𝑥𝑦";
              body =
                Some
                  (`List
                     [
                       `Assoc
                         [
                           ("type", `String "TextualBody");
                           ("value", `String "a product 🎉");
                           ("purpose", `String "commenting");
                           ("format", `String "text/plain");
                         ];
                     ]);
              id = "EC6ecBvKDj4WZEcB_2k2z";
            };
          Derived
            {
              why =
                "an annotation of a resource as a whole, the link from a \
                 resource to one generated from it: its anchor is the empty \
                 string, written as two double quotes, and it is a member like \
                 any other";
              resource_id = "res-1";
              motivation = Linking;
              anchor = "";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "SpecificResource");
                       ("source", `String "res-2");
                       ("purpose", `String "linking");
                     ]);
              id = "xdaSX40cMJa46S2JHwFtC";
            };
          Derived
            {
              why =
                "names are ordered by code point, not by UTF-16 code unit: the \
                 fullwidth `ｚ` (U+FF5A) comes before the emoji (U+1F600), \
                 whose first UTF-16 unit, D83D, is the lesser; ordered by unit \
                 the id would be 2VS31GK5k_0lv4Pz-ei7o";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "TextualBody");
                       ("value", `String "an author");
                       ("😀", `Int 1);
                       ("ｚ", `Int 2);
                     ]);
              id = "ezkXvdosD9657eaaCQKLh";
            };
          Derived
            {
              why =
                "2^53, the greatest whole number every double up to it holds, \
                 is written as its digits";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "TextualBody");
                       ("value", `String "seven");
                       ("n", `Int 9007199254740992);
                     ]);
              id = "stxpUp7INq8MAV5gZZA84";
            };
          Derived
            {
              why = "-2^53 is written as its digits";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "TextualBody");
                       ("value", `String "seven");
                       ("n", `Int (-9007199254740992));
                     ]);
              id = "nLZlcjZseAwXYiugKT6oY";
            };
          Derived
            {
              why =
                "2^53 written with a fraction is 2^53, written as its digits";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                Some
                  (`Assoc
                     [
                       ("type", `String "TextualBody");
                       ("value", `String "seven");
                       ("n", `Intlit "9007199254740992.0");
                     ]);
              id = "stxpUp7INq8MAV5gZZA84";
            };
          Refused
            {
              why =
                "2^53 + 1, which no double holds, is refused: it is never \
                 taken as the double nearest it, 2^53";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Int 9007199254740993);
                  ];
            };
          Refused
            {
              why =
                "2^53 + 1 written with a fraction is the same number, refused";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Intlit "9007199254740993.0");
                  ];
            };
          Refused
            {
              why =
                "2^53 + 1 written with an exponent is the same number, refused";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Intlit "9.007199254740993e15");
                  ];
            };
          Refused
            {
              why =
                "-(2^53 + 1) is refused: what is refused is a magnitude past \
                 2^53";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Int (-9007199254740993));
                  ];
            };
          Refused
            {
              why = "2^53 + 2, which a double holds, is past 2^53, and refused";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Int 9007199254740994);
                  ];
            };
          Refused
            {
              why = "2^63, past every 64-bit signed integer, is refused";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Intlit "9223372036854775808");
                  ];
            };
          Refused
            {
              why =
                "1e21, a whole number a double holds, is past 2^53, and refused";
              resource_id = "res-1";
              motivation = Commenting;
              anchor = "0:12:Ada Lovelace";
              body =
                `Assoc
                  [
                    ("type", `String "TextualBody");
                    ("value", `String "seven");
                    ("n", `Intlit "1e21");
                  ];
            };
        ];
    }
